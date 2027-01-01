import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../data/global_tech_catalog.dart';
import '../l10n/app_strings.dart';
import '../models/models.dart';
import '../services/backup_service.dart';

enum InvoiceStatus { paid, partial, unpaid, overdue, cancelled, draft }

class WorkspaceMeta {
  final String id;
  String name;
  String? pinCode;

  WorkspaceMeta({required this.id, required this.name, this.pinCode});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'pinCode': pinCode};
  factory WorkspaceMeta.fromJson(Map<String, dynamic> j) => WorkspaceMeta(
        id: j['id'] ?? 'default',
        name: j['name'] ?? 'Main Firm',
        pinCode: j['pinCode'],
      );
}

class GstHelper {
  static String? stateFromGstin(String gstin) {
    final g = gstin.trim().toUpperCase();
    if (g.length < 2) return null;
    final code = g.substring(0, 2);
    for (final st in indianStates) {
      if (st.contains('($code)')) return st;
    }
    return null;
  }

  static String? panFromGstin(String gstin) {
    final g = gstin.trim().toUpperCase();
    if (g.length >= 12) return g.substring(2, 12);
    return null;
  }

  static String amountInWords(double amount, {String currency = 'INR'}) {
    final int rupees = amount.round().abs();
    final prefix = currency == 'INR' ? 'Rupees ' : '$currency ';
    if (rupees == 0) return '${prefix}Zero Only';
    return '$prefix${_convertIndian(rupees)} Only';
  }

  static const _ones = [
    '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
    'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
    'Seventeen', 'Eighteen', 'Nineteen',
  ];
  static const _tens = [
    '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty',
    'Ninety',
  ];

  static String _belowHundred(int n) {
    if (n < 20) return _ones[n];
    final t = _tens[n ~/ 10];
    final o = _ones[n % 10];
    return o.isEmpty ? t : '$t $o';
  }

  static String _convertIndian(int n) {
    if (n == 0) return '';
    final parts = <String>[];
    final crore = n ~/ 10000000;
    n %= 10000000;
    final lakh = n ~/ 100000;
    n %= 100000;
    final thousand = n ~/ 1000;
    n %= 1000;
    final hundred = n ~/ 100;
    n %= 100;

    if (crore > 0) parts.add('${_convertIndian(crore)} Crore');
    if (lakh > 0) parts.add('${_belowHundred(lakh)} Lakh');
    if (thousand > 0) parts.add('${_belowHundred(thousand)} Thousand');
    if (hundred > 0) parts.add('${_ones[hundred]} Hundred');
    if (n > 0) parts.add(_belowHundred(n));
    return parts.join(' ');
  }
}

class AppStore extends ChangeNotifier {
  static const String appVersion = '4.1.0';
  static const int appBuild = 5;
  static const _storageKeyV2 = 'hisabflow_db_v2';
  static const _workspacesKey = 'hisabflow_workspaces_v3';
  static const _activeWsKey = 'hisabflow_active_ws_v3';
  static const _langKey = 'hisabflow_lang_v2';
  static const _onboardKey = 'hisabflow_onboarded_v2';
  static const _accentKey = 'korabill_accent_v4';
  static const _autoBackupKey = 'korabill_auto_backup_v4';
  static const _retentionKey = 'korabill_backup_retention_v4';
  static const _lastAutoBackupAtKey = 'korabill_last_auto_backup_at_v4';
  static const _lastAutoBackupPathKey = 'korabill_last_auto_backup_path_v4';
  static const _contactsPromptKey = 'korabill_contacts_prompt_v41';
  final _uuid = const Uuid();

  String _wsStorageKey(String wsId) =>
      wsId == 'default' ? 'hisabflow_db_v3' : 'hisabflow_db_v3_$wsId';

  bool _loaded = false;
  bool get loaded => _loaded;

  bool isOnboarded = false;
  bool contactsPromptShown = false;

  int accentThemeIndex = 0;
  bool autoBackupEnabled = true;
  int backupRetentionDays = 15;
  DateTime? lastAutoBackupAt;
  String? lastAutoBackupPath;
  bool _backupInFlight = false;

  AppLang _lang = AppLang.en;
  AppLang get lang => _lang;
  AppStrings get s => AppStrings(_lang);

  List<WorkspaceMeta> workspaces = [
    WorkspaceMeta(id: 'default', name: 'Main Firm'),
  ];
  String activeWorkspaceId = 'default';

  List<String> customExpenseCategories = [];
  List<String> get allExpenseCategories {
    final merged = <String>[...expenseCategories];
    for (final c in customExpenseCategories) {
      if (!merged.contains(c)) merged.insert(0, c);
    }
    return merged;
  }

  late BusinessProfile profile;
  List<Party> parties = [];
  List<CatalogItem> items = [];
  List<Invoice> invoices = [];
  List<PaymentRecord> payments = [];
  List<Expense> expenses = [];
  List<BankAccount> accounts = [];
  List<AccountTransfer> transfers = [];
  List<RecurringContract> retainers = [];
  List<AuditEntry> auditLogs = [];

  int _invoiceCounter = 0;
  int _quoteCounter = 0;
  int _proformaCounter = 0;
  int _otherCounter = 0;

  bool pinUnlocked = true;

  AppStore() {
    _loadEmptySlate();
    init();
  }

  WorkspaceMeta get activeWorkspace => workspaces.firstWhere(
        (w) => w.id == activeWorkspaceId,
        orElse: () => workspaces.first,
      );

  void _loadEmptySlate() {
    profile = BusinessProfile(
      name: 'My Business',
      tagline: 'IT Services & Technology Solutions',
      ownerName: '',
      phone: '',
      email: '',
      website: '',
      address: '',
      state: 'Karnataka (29)',
      gstin: '',
      pan: '',
      lutNumber: '',
      upiId: '',
      bankName: '',
      accountNumber: '',
      ifscCode: '',
      bankBranch: '',
      invoicePrefix: 'HF',
      financialYear: '26-27',
      defaultTerms:
          '1. Payment due within 15 days of invoice date.\n2. Please mention Invoice No. while transferring.',
      signatoryName: 'Authorized Signatory',
      defaultTheme: InvoiceThemeStyle.classicIndigo,
    );
    customExpenseCategories = [];
    parties = [];
    items = [];
    invoices = [];
    payments = [];
    expenses = [];
    accounts = [
      BankAccount(
        id: 'acc_cash',
        name: 'Cash in Hand',
        type: 'Cash',
        openingBalance: 0,
      ),
    ];
    transfers = [];
    retainers = [];
    auditLogs = [];
    _invoiceCounter = 0;
    _quoteCounter = 0;
    _proformaCounter = 0;
    _otherCounter = 0;
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_langKey);
      if (savedLang == 'hi') _lang = AppLang.hi;
      isOnboarded = prefs.getBool(_onboardKey) ?? false;
      contactsPromptShown = prefs.getBool(_contactsPromptKey) ?? false;
      accentThemeIndex = (prefs.getInt(_accentKey) ?? 0).clamp(0, 4);
      autoBackupEnabled = prefs.getBool(_autoBackupKey) ?? true;
      backupRetentionDays = prefs.getInt(_retentionKey) ?? 15;
      final lastAtStr = prefs.getString(_lastAutoBackupAtKey);
      if (lastAtStr != null && lastAtStr.isNotEmpty) {
        lastAutoBackupAt = DateTime.tryParse(lastAtStr);
      }
      lastAutoBackupPath = prefs.getString(_lastAutoBackupPathKey);

      final wsRaw = prefs.getString(_workspacesKey);
      if (wsRaw != null && wsRaw.isNotEmpty) {
        workspaces = (jsonDecode(wsRaw) as List)
            .map((e) => WorkspaceMeta.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (workspaces.isEmpty) {
        workspaces = [WorkspaceMeta(id: 'default', name: 'Main Firm')];
      }
      activeWorkspaceId = prefs.getString(_activeWsKey) ?? workspaces.first.id;
      if (!workspaces.any((w) => w.id == activeWorkspaceId)) {
        activeWorkspaceId = workspaces.first.id;
      }

      // Load v3 workspace DB, or gracefully migrate v2 default DB
      String? raw = prefs.getString(_wsStorageKey(activeWorkspaceId));
      if ((raw == null || raw.isEmpty) && activeWorkspaceId == 'default') {
        raw = prefs.getString(_storageKeyV2);
      }
      if (raw != null && raw.isNotEmpty) {
        _importJsonMap(jsonDecode(raw) as Map<String, dynamic>);
      }
      if (profile.pinCode != null && profile.pinCode!.length == 4) {
        pinUnlocked = false;
      }
    } catch (_) {
      // Clean offline fallback
    }
    _loaded = true;
    notifyListeners();
    // Run daily 12:00 AM catch-up auto-backup if due and user has real data
    if (isOnboarded && autoBackupEnabled) {
      runAutoBackupIfDue();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _wsStorageKey(activeWorkspaceId),
        exportBackupJson(),
      );
      await prefs.setString(
        _workspacesKey,
        jsonEncode(workspaces.map((w) => w.toJson()).toList()),
      );
      await prefs.setString(_activeWsKey, activeWorkspaceId);
      await prefs.setString(_langKey, _lang.name);
      await prefs.setBool(_onboardKey, isOnboarded);
      await prefs.setBool(_contactsPromptKey, contactsPromptShown);
      await prefs.setInt(_accentKey, accentThemeIndex);
      await prefs.setBool(_autoBackupKey, autoBackupEnabled);
      await prefs.setInt(_retentionKey, backupRetentionDays);
      if (lastAutoBackupAt != null) {
        await prefs.setString(
            _lastAutoBackupAtKey, lastAutoBackupAt!.toIso8601String());
      }
      if (lastAutoBackupPath != null) {
        await prefs.setString(_lastAutoBackupPathKey, lastAutoBackupPath!);
      }
    } catch (_) {}
  }

  // ---- v4.1.0 Phone Contacts Sync ----
  void markContactsPromptShown() {
    contactsPromptShown = true;
    _persist();
    notifyListeners();
  }

  /// Imports phone contacts in a single batch, skipping duplicates by normalized 10-digit phone or name.
  int importPartiesBatch(List<Party> incoming) {
    final existingPhones = <String>{};
    final existingNames = <String>{};
    String normPhone(String raw) {
      final d = raw.replaceAll(RegExp(r'\D'), '');
      return d.length > 10 ? d.substring(d.length - 10) : d;
    }

    for (final p in parties) {
      final np = normPhone(p.phone);
      if (np.length >= 7) existingPhones.add(np);
      final nn = p.name.trim().toLowerCase();
      if (nn.isNotEmpty) existingNames.add(nn);
    }

    int added = 0;
    for (final p in incoming) {
      final np = normPhone(p.phone);
      final nn = p.name.trim().toLowerCase();
      if (np.length >= 7 && existingPhones.contains(np)) continue;
      if (np.length < 7 && nn.isNotEmpty && existingNames.contains(nn)) {
        continue;
      }
      parties.add(p);
      if (np.length >= 7) existingPhones.add(np);
      if (nn.isNotEmpty) existingNames.add(nn);
      added++;
    }

    if (added > 0) {
      parties.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      _log('CONTACTS_SYNCED', 'Imported $added phone contacts into Parties');
      _persist();
      notifyListeners();
    }
    return added;
  }

  // ---- v4.0.0 Theme & Auto-Backup Controls ----
  void setAccentTheme(int index) {
    accentThemeIndex = index.clamp(0, 4);
    _persist();
    notifyListeners();
  }

  void setAutoBackupEnabled(bool enabled) {
    autoBackupEnabled = enabled;
    _persist();
    notifyListeners();
  }

  void setBackupRetentionDays(int days) {
    backupRetentionDays = days.clamp(3, 60);
    _persist();
    notifyListeners();
  }

  Future<BackupFileInfo?> createManualBackup() async {
    final saved = await BackupService.saveBackupFile(
      exportBackupJson(),
      isAuto: false,
      retentionDays: backupRetentionDays,
    );
    if (saved != null) {
      _log('MANUAL_BACKUP', 'Saved backup file: ${saved.name}');
      await _persist();
      notifyListeners();
    }
    return saved;
  }

  Future<BackupFileInfo?> runAutoBackupIfDue({bool force = false}) async {
    if (!autoBackupEnabled && !force) return null;
    if (_backupInFlight) return null;
    if (!force && !BackupService.shouldRunAutoBackup(lastAutoBackupAt)) {
      return null;
    }
    _backupInFlight = true;
    try {
      final saved = await BackupService.saveBackupFile(
        exportBackupJson(),
        isAuto: true,
        retentionDays: backupRetentionDays,
      );
      if (saved != null) {
        lastAutoBackupAt = DateTime.now();
        lastAutoBackupPath = saved.path;
        _log('AUTO_BACKUP', 'Daily auto-backup saved: ${saved.name}');
        await _persist();
        notifyListeners();
      }
      return saved;
    } finally {
      _backupInFlight = false;
    }
  }

  // ---- Offline Multi-User Workspaces ----
  Future<void> createWorkspace(String name, {String? pinCode}) async {
    await _persist();
    final id = 'ws_${DateTime.now().millisecondsSinceEpoch}';
    final cleanPin = (pinCode != null && pinCode.length == 4) ? pinCode : null;
    workspaces.add(WorkspaceMeta(id: id, name: name.trim(), pinCode: cleanPin));
    activeWorkspaceId = id;
    _loadEmptySlate();
    profile.name = name.trim();
    profile.pinCode = cleanPin;
    isOnboarded = true;
    pinUnlocked = true;
    _log('WORKSPACE_CREATED', 'Created offline workspace: ${name.trim()}');
    await _persist();
    notifyListeners();
  }

  Future<void> switchWorkspace(String workspaceId) async {
    if (workspaceId == activeWorkspaceId) return;
    await _persist();
    activeWorkspaceId = workspaceId;
    _loadEmptySlate();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_wsStorageKey(workspaceId));
      if (raw != null && raw.isNotEmpty) {
        _importJsonMap(jsonDecode(raw) as Map<String, dynamic>);
      } else {
        profile.name = activeWorkspace.name;
        profile.pinCode = activeWorkspace.pinCode;
      }
      pinUnlocked = profile.pinCode == null || profile.pinCode!.length != 4;
      await prefs.setString(_activeWsKey, activeWorkspaceId);
    } catch (_) {}
    notifyListeners();
  }

  // ---- Custom Expense Categories ----
  void addExpenseCategory(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || allExpenseCategories.contains(trimmed)) return;
    customExpenseCategories.add(trimmed);
    _log('CATEGORY_ADDED', 'Added custom expense category: $trimmed');
    _persist();
    notifyListeners();
  }

  void removeExpenseCategory(String name) {
    customExpenseCategories.remove(name);
    _persist();
    notifyListeners();
  }

  void completeOnboarding({BusinessProfile? updatedProfile}) {
    if (updatedProfile != null) {
      profile = updatedProfile;
      final ws = activeWorkspace;
      ws.name = updatedProfile.name;
      _log('SETUP_COMPLETE', 'Configured business profile: ${profile.name}');
    }
    isOnboarded = true;
    _persist();
    notifyListeners();
  }

  void _log(String action, String detail) {
    auditLogs.insert(
      0,
      AuditEntry(
        id: _uuid.v4(),
        timestamp: DateTime.now(),
        action: action,
        detail: detail,
      ),
    );
    if (auditLogs.length > 300) {
      auditLogs = auditLogs.take(300).toList();
    }
  }

  void toggleLanguage() {
    _lang = _lang == AppLang.en ? AppLang.hi : AppLang.en;
    _persist();
    notifyListeners();
  }

  void setLanguage(AppLang newLang) {
    _lang = newLang;
    _persist();
    notifyListeners();
  }

  void unlockWithPin(String pin) {
    if (profile.pinCode == pin) {
      pinUnlocked = true;
      notifyListeners();
    }
  }

  void updateProfile(BusinessProfile updated) {
    profile = updated;
    activeWorkspace.name = updated.name;
    activeWorkspace.pinCode = updated.pinCode;
    _log('PROFILE_UPDATED', 'Updated business profile & invoice settings');
    _persist();
    notifyListeners();
  }

  String nextDocNumber(DocType type) {
    final fy = profile.financialYear;
    final prefix = profile.invoicePrefix.isEmpty ? 'HF' : profile.invoicePrefix;
    int num;
    switch (type) {
      case DocType.taxInvoice:
      case DocType.nonGstBill:
        num = _invoiceCounter + 1;
        break;
      case DocType.quotation:
        num = _quoteCounter + 1;
        break;
      case DocType.proforma:
        num = _proformaCounter + 1;
        break;
      default:
        num = _otherCounter + 1;
    }
    return '$prefix/$fy/${type.shortCode()}-${num.toString().padLeft(3, '0')}';
  }

  void _bumpCounter(DocType type) {
    switch (type) {
      case DocType.taxInvoice:
      case DocType.nonGstBill:
        _invoiceCounter++;
        break;
      case DocType.quotation:
        _quoteCounter++;
        break;
      case DocType.proforma:
        _proformaCounter++;
        break;
      default:
        _otherCounter++;
    }
  }

  double paidForInvoice(String invoiceId) => payments
      .where((p) => p.invoiceId == invoiceId)
      .fold(0.0, (s, p) => s + p.amount + p.settlementDiscount);

  double balanceForInvoice(Invoice inv) {
    if (inv.isCancelled) return 0;
    final paid = paidForInvoice(inv.id);
    return (inv.netPayableInr - paid).clamp(0.0, double.infinity);
  }

  InvoiceStatus statusOfInvoice(Invoice inv) {
    if (inv.isCancelled) return InvoiceStatus.cancelled;
    if (inv.docType == DocType.quotation ||
        inv.docType == DocType.proforma ||
        inv.docType == DocType.deliveryChallan ||
        inv.docType == DocType.purchaseOrder) {
      return InvoiceStatus.draft;
    }
    final paid = paidForInvoice(inv.id);
    final due = inv.netPayableInr;
    if (paid >= due - 1.0) return InvoiceStatus.paid;
    if (paid > 0.5) return InvoiceStatus.partial;
    if (inv.dueDate.isBefore(DateTime.now())) return InvoiceStatus.overdue;
    return InvoiceStatus.unpaid;
  }

  Party? partyById(String id) {
    try {
      return parties.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  void saveParty(Party party) {
    final idx = parties.indexWhere((p) => p.id == party.id);
    if (idx >= 0) {
      parties[idx] = party;
      _log('PARTY_UPDATED', 'Updated ${party.name}');
    } else {
      parties.insert(0, party);
      _log('PARTY_CREATED', 'Added ${party.name} (${party.type.name})');
    }
    _persist();
    notifyListeners();
  }

  void deleteParty(String partyId) {
    final p = partyById(partyId);
    parties.removeWhere((e) => e.id == partyId);
    if (p != null) _log('PARTY_DELETED', 'Removed ${p.name}');
    _persist();
    notifyListeners();
  }

  double partyBalance(String partyId) {
    final party = partyById(partyId);
    if (party == null) return 0;
    double bal = party.openingBalance;
    if (party.type == PartyType.customer) {
      for (final inv in invoices) {
        if (inv.partyId != partyId || inv.isCancelled) continue;
        if (inv.docType == DocType.taxInvoice ||
            inv.docType == DocType.nonGstBill) {
          bal += inv.netPayableInr;
        } else if (inv.docType == DocType.creditNote) {
          bal -= inv.netPayableInr;
        }
      }
      for (final p in payments) {
        if (p.partyId != partyId) continue;
        bal += p.isIncoming ? -(p.amount + p.settlementDiscount) : p.amount;
      }
    } else {
      for (final inv in invoices) {
        if (inv.partyId != partyId || inv.isCancelled) continue;
        if (inv.docType == DocType.purchaseBill) {
          bal += inv.netPayableInr;
        } else if (inv.docType == DocType.debitNote) {
          bal -= inv.netPayableInr;
        }
      }
      for (final p in payments) {
        if (p.partyId != partyId) continue;
        bal += !p.isIncoming ? -(p.amount + p.settlementDiscount) : p.amount;
      }
    }
    return bal;
  }

  void saveItem(CatalogItem item) {
    final idx = items.indexWhere((i) => i.id == item.id);
    if (idx >= 0) {
      items[idx] = item;
      _log('ITEM_UPDATED', 'Updated ${item.name}');
    } else {
      items.insert(0, item);
      _log('ITEM_CREATED', 'Added ${item.name} (SAC/HSN ${item.hsnSac})');
    }
    _persist();
    notifyListeners();
  }

  CatalogItem addFromGlobalCatalog(
    GlobalCatalogEntry entry, {
    required double salePrice,
    double purchasePrice = 0,
    double? gstRate,
    bool? trackStock,
    double stockQty = 0,
    String serialOrKey = '',
    String unit = '',
  }) {
    final item = CatalogItem(
      id: _uuid.v4(),
      name: entry.name,
      description: entry.description.isEmpty ? entry.group : entry.description,
      category: entry.category,
      hsnSac: entry.hsnSac,
      unit: unit.trim().isEmpty ? entry.unit : unit.trim(),
      salePrice: salePrice,
      purchasePrice: purchasePrice,
      gstRate: gstRate ?? entry.defaultGst,
      trackStock: trackStock ?? entry.trackStock,
      stockQty: stockQty,
      serialOrKey: serialOrKey.trim(),
    );
    saveItem(item);
    return item;
  }

  void deleteItem(String itemId) {
    final matches = items.where((e) => e.id == itemId).toList();
    items.removeWhere((e) => e.id == itemId);
    if (matches.isNotEmpty) {
      _log('ITEM_DELETED', 'Removed ${matches.first.name}');
    }
    _persist();
    notifyListeners();
  }

  void adjustStock(String itemId, double delta, String reason) {
    final idx = items.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    items[idx].stockQty = (items[idx].stockQty + delta).clamp(0.0, 999999.0);
    _log('STOCK_ADJUST',
        '${items[idx].name}: ${delta >= 0 ? '+' : ''}$delta ($reason)');
    _persist();
    notifyListeners();
  }

  void saveInvoice(
    Invoice inv, {
    bool isNew = false,
    double? initialPayment,
    PaymentMode? initialMode,
    String? initialAccountId,
  }) {
    final idx = invoices.indexWhere((i) => i.id == inv.id);
    if (idx >= 0) {
      invoices[idx] = inv;
      _log('INVOICE_UPDATED', 'Updated ${inv.number} (${inv.partyName})');
    } else {
      invoices.insert(0, inv);
      if (isNew) _bumpCounter(inv.docType);
      if (inv.docType == DocType.taxInvoice ||
          inv.docType == DocType.nonGstBill) {
        for (final line in inv.items) {
          if (line.itemId != null) {
            final itemIdx = items.indexWhere((e) => e.id == line.itemId);
            if (itemIdx >= 0 && items[itemIdx].trackStock) {
              items[itemIdx].stockQty =
                  (items[itemIdx].stockQty - line.qty).clamp(0.0, 999999.0);
            }
          }
        }
      } else if (inv.docType == DocType.purchaseBill ||
          inv.docType == DocType.creditNote) {
        for (final line in inv.items) {
          if (line.itemId != null) {
            final itemIdx = items.indexWhere((e) => e.id == line.itemId);
            if (itemIdx >= 0 && items[itemIdx].trackStock) {
              items[itemIdx].stockQty += line.qty;
            }
          }
        }
      }
      _log('INVOICE_CREATED',
          'Created ${inv.docType.label(false)} ${inv.number} for ${inv.partyName}');
    }

    if (initialPayment != null && initialPayment > 0) {
      addPayment(
        PaymentRecord(
          id: _uuid.v4(),
          isIncoming: !inv.docType.isPurchaseLike,
          partyId: inv.partyId,
          partyName: inv.partyName,
          invoiceId: inv.id,
          invoiceNumber: inv.number,
          accountId: initialAccountId ?? accounts.first.id,
          date: inv.issueDate,
          amount: initialPayment,
          mode: initialMode ?? PaymentMode.upi,
          notes: 'Received at invoice creation',
        ),
        silent: true,
      );
    }

    _persist();
    notifyListeners();
  }

  void cancelInvoice(String invoiceId) {
    final idx = invoices.indexWhere((i) => i.id == invoiceId);
    if (idx < 0) return;
    invoices[idx].isCancelled = true;
    _log('INVOICE_CANCELLED', 'Cancelled ${invoices[idx].number}');
    _persist();
    notifyListeners();
  }

  void deleteInvoice(String invoiceId) {
    final matches = invoices.where((i) => i.id == invoiceId).toList();
    invoices.removeWhere((i) => i.id == invoiceId);
    payments.removeWhere((p) => p.invoiceId == invoiceId);
    if (matches.isNotEmpty) {
      _log('INVOICE_DELETED', 'Deleted ${matches.first.number}');
    }
    _persist();
    notifyListeners();
  }

  Invoice convertDocument(Invoice source, DocType targetType) {
    final newInv = Invoice(
      id: _uuid.v4(),
      number: nextDocNumber(targetType),
      docType: targetType,
      issueDate: DateTime.now(),
      dueDate: DateTime.now().add(const Duration(days: 15)),
      partyId: source.partyId,
      partyName: source.partyName,
      partyGstin: source.partyGstin,
      placeOfSupply: source.placeOfSupply,
      projectName: source.projectName,
      poNumber: source.poNumber,
      currency: source.currency,
      exchangeRate: source.exchangeRate,
      isExportLut: source.isExportLut,
      items: source.items.map((e) => e.copyWith()).toList(),
      extraDiscount: source.extraDiscount,
      tdsSection: source.tdsSection,
      roundOffEnabled: source.roundOffEnabled,
      notes: source.notes,
      terms: source.terms.isEmpty ? profile.defaultTerms : source.terms,
      referenceInvoiceId: source.id,
    );
    saveInvoice(newInv, isNew: true);
    return newInv;
  }

  void addPayment(PaymentRecord p, {bool silent = false}) {
    payments.insert(0, p);
    _log(
      p.isIncoming ? 'PAYMENT_IN' : 'PAYMENT_OUT',
      '${p.isIncoming ? 'Received' : 'Paid'} ₹${p.amount.toStringAsFixed(0)} (${p.partyName}${p.invoiceNumber != null ? ' • ${p.invoiceNumber}' : ''})',
    );
    if (!silent) {
      _persist();
      notifyListeners();
    }
  }

  void saveExpense(Expense exp) {
    final idx = expenses.indexWhere((e) => e.id == exp.id);
    if (idx >= 0) {
      expenses[idx] = exp;
      _log('EXPENSE_UPDATED', 'Updated expense ${exp.title}');
    } else {
      expenses.insert(0, exp);
      _log('EXPENSE_ADDED',
          'Added ${exp.category}: ${exp.title} (₹${exp.totalAmount.toStringAsFixed(0)})');
    }
    _persist();
    notifyListeners();
  }

  void deleteExpense(String id) {
    expenses.removeWhere((e) => e.id == id);
    _log('EXPENSE_DELETED', 'Removed expense record');
    _persist();
    notifyListeners();
  }

  BankAccount? accountById(String id) {
    try {
      return accounts.firstWhere((a) => a.id == id);
    } catch (_) {
      return accounts.isNotEmpty ? accounts.first : null;
    }
  }

  double accountBalance(String accountId) {
    final acc = accountById(accountId);
    if (acc == null) return 0;
    double bal = acc.openingBalance;
    for (final p in payments) {
      if (p.accountId != accountId) continue;
      bal += p.isIncoming ? p.amount : -p.amount;
    }
    for (final e in expenses) {
      if (e.accountId != accountId) continue;
      bal -= e.totalAmount;
    }
    for (final t in transfers) {
      if (t.fromAccountId == accountId) bal -= t.amount;
      if (t.toAccountId == accountId) bal += t.amount;
    }
    return bal;
  }

  void addBankAccount(BankAccount acc) {
    accounts.add(acc);
    _log('BANK_ADDED', 'Added account ${acc.name}');
    _persist();
    notifyListeners();
  }

  void deleteBankAccount(String id) {
    if (accounts.length <= 1) return;
    accounts.removeWhere((a) => a.id == id);
    _persist();
    notifyListeners();
  }

  void addTransfer(AccountTransfer tr) {
    transfers.insert(0, tr);
    _log('FUND_TRANSFER', 'Transferred ₹${tr.amount.toStringAsFixed(0)}');
    _persist();
    notifyListeners();
  }

  void saveRetainer(RecurringContract c) {
    final idx = retainers.indexWhere((r) => r.id == c.id);
    if (idx >= 0) {
      retainers[idx] = c;
    } else {
      retainers.insert(0, c);
      _log('RETAINER_ADDED', 'Created retainer ${c.title} for ${c.partyName}');
    }
    _persist();
    notifyListeners();
  }

  void deleteRetainer(String id) {
    retainers.removeWhere((r) => r.id == id);
    _log('RETAINER_DELETED', 'Removed recurring retainer');
    _persist();
    notifyListeners();
  }

  void toggleRetainerActive(String id) {
    final idx = retainers.indexWhere((r) => r.id == id);
    if (idx < 0) return;
    retainers[idx].active = !retainers[idx].active;
    _persist();
    notifyListeners();
  }

  Invoice generateInvoiceFromRetainer(RecurringContract c) {
    final party = partyById(c.partyId);
    final inv = Invoice(
      id: _uuid.v4(),
      number: nextDocNumber(DocType.taxInvoice),
      docType: DocType.taxInvoice,
      issueDate: DateTime.now(),
      dueDate: DateTime.now().add(Duration(days: party?.paymentTermDays ?? 15)),
      partyId: c.partyId,
      partyName: c.partyName,
      partyGstin: party?.gstin ?? '',
      placeOfSupply: party?.state ?? profile.state,
      projectName: c.title,
      isExportLut: party?.state.contains('Export') ?? false,
      items: [
        InvoiceItem(
          name: c.title,
          description: '${c.cycle.label(false)} Retainer / AMC Billing',
          hsnSac: c.hsnSac,
          qty: 1,
          unit: c.cycle.label(false),
          rate: c.amount,
          gstRate: (party?.state.contains('Export') ?? false) ? 0 : c.gstRate,
        ),
      ],
      tdsSection: c.tdsSection,
      notes: 'Generated from recurring contract: ${c.title}',
      terms: profile.defaultTerms,
    );
    saveInvoice(inv, isNew: true);
    c.nextDueDate = DateTime(
      c.nextDueDate.year,
      c.nextDueDate.month + c.cycle.months,
      c.nextDueDate.day,
    );
    _log('RETAINER_BILLED', 'Generated ${inv.number} from ${c.title}');
    _persist();
    notifyListeners();
    return inv;
  }

  double get totalReceivables => parties
      .where((p) => p.type == PartyType.customer)
      .fold(0.0, (s, p) => s + partyBalance(p.id).clamp(0.0, double.infinity));

  double get totalPayables => parties
      .where((p) => p.type == PartyType.vendor)
      .fold(0.0, (s, p) => s + partyBalance(p.id).clamp(0.0, double.infinity));

  double get totalCashAndBank =>
      accounts.fold(0.0, (s, a) => s + accountBalance(a.id));

  double get totalCollectedAmount => invoices
      .where((i) => !i.isCancelled && i.docType.affectsReceivables && statusOfInvoice(i) == InvoiceStatus.paid)
      .fold(0.0, (s, i) => s + i.netPayableInr);

  double get totalOverdueAmount => invoices
      .where((i) => !i.isCancelled && i.docType.affectsReceivables && statusOfInvoice(i) == InvoiceStatus.overdue)
      .fold(0.0, (s, i) => s + balanceForInvoice(i));

  double get totalRevenueTaxable =>
      invoices
          .where((i) =>
              !i.isCancelled &&
              (i.docType == DocType.taxInvoice ||
                  i.docType == DocType.nonGstBill))
          .fold(0.0, (s, i) => s + i.taxableValue * i.exchangeRate) -
      invoices
          .where((i) => !i.isCancelled && i.docType == DocType.creditNote)
          .fold(0.0, (s, i) => s + i.taxableValue * i.exchangeRate);

  double get thisMonthRevenue {
    final now = DateTime.now();
    return invoices
        .where((i) =>
            !i.isCancelled &&
            (i.docType == DocType.taxInvoice ||
                i.docType == DocType.nonGstBill) &&
            i.issueDate.year == now.year &&
            i.issueDate.month == now.month)
        .fold(0.0, (s, i) => s + i.grandTotalInr);
  }

  double get totalExpensesAmount => expenses.fold(0.0, (s, e) => s + e.amount);

  double get totalPurchaseTaxable => invoices
      .where((i) => !i.isCancelled && i.docType == DocType.purchaseBill)
      .fold(0.0, (s, i) => s + i.taxableValue * i.exchangeRate);

  double get netProfit =>
      totalRevenueTaxable - totalExpensesAmount - totalPurchaseTaxable;

  double get outputGst =>
      invoices
          .where((i) => !i.isCancelled && i.docType == DocType.taxInvoice)
          .fold(0.0, (s, i) => s + i.taxTotal * i.exchangeRate) -
      invoices
          .where((i) => !i.isCancelled && i.docType == DocType.creditNote)
          .fold(0.0, (s, i) => s + i.taxTotal * i.exchangeRate);

  double get inputGst =>
      invoices
          .where((i) => !i.isCancelled && i.docType == DocType.purchaseBill)
          .fold(0.0, (s, i) => s + i.taxTotal * i.exchangeRate) +
      expenses.fold(0.0, (s, e) => s + e.gstAmount);

  double get totalTdsReceivable => invoices
      .where((i) =>
          !i.isCancelled &&
          (i.docType == DocType.taxInvoice || i.docType == DocType.nonGstBill))
      .fold(0.0, (s, i) => s + i.tdsAmount * i.exchangeRate);

  double get inventoryAssetValue => items
      .where((i) => i.trackStock)
      .fold(0.0, (s, i) => s + (i.stockQty * i.purchasePrice));

  Map<String, double> get receivableAgeingBuckets {
    final buckets = {
      '0–15 Days': 0.0,
      '16–30 Days': 0.0,
      '31–60 Days': 0.0,
      '60+ Days': 0.0,
    };
    final now = DateTime.now();
    for (final inv in invoices) {
      if (inv.isCancelled || !inv.docType.affectsReceivables) continue;
      if (inv.docType == DocType.creditNote) continue;
      final due = balanceForInvoice(inv);
      if (due <= 0.5) continue;
      final days = now.difference(inv.issueDate).inDays;
      if (days <= 15) {
        buckets['0–15 Days'] = buckets['0–15 Days']! + due;
      } else if (days <= 30) {
        buckets['16–30 Days'] = buckets['16–30 Days']! + due;
      } else if (days <= 60) {
        buckets['31–60 Days'] = buckets['31–60 Days']! + due;
      } else {
        buckets['60+ Days'] = buckets['60+ Days']! + due;
      }
    }
    return buckets;
  }

  Map<String, Map<String, double>> get hsnSacSummary {
    final map = <String, Map<String, double>>{};
    for (final inv in invoices) {
      if (inv.isCancelled || inv.docType != DocType.taxInvoice) continue;
      for (final item in inv.items) {
        final code = item.hsnSac.isEmpty ? 'N/A' : item.hsnSac;
        map.putIfAbsent(code, () => {'qty': 0, 'taxable': 0, 'tax': 0});
        map[code]!['qty'] = map[code]!['qty']! + item.qty;
        map[code]!['taxable'] =
            map[code]!['taxable']! + item.taxableValue * inv.exchangeRate;
        if (!inv.isExportLut) {
          map[code]!['tax'] =
              map[code]!['tax']! + item.taxAmount * inv.exchangeRate;
        }
      }
    }
    return map;
  }

  List<Map<String, dynamic>> get daybookEntries {
    final list = <Map<String, dynamic>>[];
    for (final inv in invoices) {
      if (inv.isCancelled) continue;
      list.add({
        'date': inv.issueDate,
        'title': '${inv.docType.label(false)} • ${inv.number}',
        'subtitle': inv.partyName,
        'amount': inv.grandTotalInr,
        'isIn': !inv.docType.isPurchaseLike,
      });
    }
    for (final p in payments) {
      list.add({
        'date': p.date,
        'title': p.isIncoming ? 'Payment In' : 'Payment Out',
        'subtitle': '${p.partyName} (${p.mode.label(false)})',
        'amount': p.amount,
        'isIn': p.isIncoming,
      });
    }
    for (final e in expenses) {
      list.add({
        'date': e.date,
        'title': 'Expense • ${e.category}',
        'subtitle': e.title,
        'amount': e.totalAmount,
        'isIn': false,
      });
    }
    list.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return list;
  }

  bool get hasAnyChartData => invoices.isNotEmpty || expenses.isNotEmpty;

  List<Map<String, dynamic>> get monthlyTrend {
    final now = DateTime.now();
    final result = <Map<String, dynamic>>[];
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    for (int offset = 5; offset >= 0; offset--) {
      final dt = DateTime(now.year, now.month - offset, 1);
      final rev = invoices
          .where((i) =>
              !i.isCancelled &&
              (i.docType == DocType.taxInvoice ||
                  i.docType == DocType.nonGstBill) &&
              i.issueDate.year == dt.year &&
              i.issueDate.month == dt.month)
          .fold(0.0, (s, i) => s + i.grandTotalInr);
      final exp = expenses
              .where((e) => e.date.year == dt.year && e.date.month == dt.month)
              .fold(0.0, (s, e) => s + e.totalAmount) +
          invoices
              .where((i) =>
                  !i.isCancelled &&
                  i.docType == DocType.purchaseBill &&
                  i.issueDate.year == dt.year &&
                  i.issueDate.month == dt.month)
              .fold(0.0, (s, i) => s + i.grandTotalInr);
      result.add({
        'label': monthNames[dt.month - 1],
        'revenue': rev,
        'expense': exp,
      });
    }
    return result;
  }

  String exportBackupJson() => const JsonEncoder.withIndent('  ').convert({
        'app': 'KoraBill',
        'version': appVersion,
        'workspaceId': activeWorkspaceId,
        'exportedAt': DateTime.now().toIso8601String(),
        'counters': {
          'invoice': _invoiceCounter,
          'quote': _quoteCounter,
          'proforma': _proformaCounter,
          'other': _otherCounter,
        },
        'customExpenseCategories': customExpenseCategories,
        'profile': profile.toJson(),
        'parties': parties.map((e) => e.toJson()).toList(),
        'items': items.map((e) => e.toJson()).toList(),
        'invoices': invoices.map((e) => e.toJson()).toList(),
        'payments': payments.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'accounts': accounts.map((e) => e.toJson()).toList(),
        'transfers': transfers.map((e) => e.toJson()).toList(),
        'retainers': retainers.map((e) => e.toJson()).toList(),
        'auditLogs': auditLogs.map((e) => e.toJson()).toList(),
      });

  String exportGstr1Json() {
    final b2b = <Map<String, dynamic>>[];
    final b2c = <Map<String, dynamic>>[];
    final exp = <Map<String, dynamic>>[];
    for (final inv in invoices) {
      if (inv.isCancelled || inv.docType != DocType.taxInvoice) continue;
      final row = {
        'inum': inv.number,
        'idt': inv.issueDate.toIso8601String().split('T').first,
        'val': double.parse(inv.grandTotalInr.toStringAsFixed(2)),
        'txval': double.parse(
            (inv.taxableValue * inv.exchangeRate).toStringAsFixed(2)),
        'tax': double.parse((inv.taxTotal * inv.exchangeRate).toStringAsFixed(2)),
        'pos': inv.placeOfSupply,
        'party': inv.partyName,
        'ctin': inv.partyGstin,
      };
      if (inv.isExportLut) {
        exp.add(row);
      } else if (inv.partyGstin.trim().isNotEmpty) {
        b2b.add(row);
      } else {
        b2c.add(row);
      }
    }
    return const JsonEncoder.withIndent('  ').convert({
      'gstin': profile.gstin,
      'fp': profile.financialYear,
      'summary': {
        'outputTax': double.parse(outputGst.toStringAsFixed(2)),
        'inputItc': double.parse(inputGst.toStringAsFixed(2)),
        'netPayable': double.parse((outputGst - inputGst).toStringAsFixed(2)),
      },
      'b2b': b2b,
      'b2cs': b2c,
      'exp': exp,
    });
  }

  String exportInvoicesCsv() {
    final buf = StringBuffer();
    buf.writeln(
        'Number,Type,Date,Party,GSTIN,PlaceOfSupply,TaxableINR,GSTINR,TDSINR,GrandTotalINR,PaidINR,BalanceINR,Status');
    for (final inv in invoices) {
      final status = statusOfInvoice(inv).name;
      buf.writeln([
        inv.number,
        inv.docType.label(false),
        inv.issueDate.toIso8601String().split('T').first,
        '"${inv.partyName.replaceAll('"', '""')}"',
        inv.partyGstin,
        '"${inv.placeOfSupply}"',
        (inv.taxableValue * inv.exchangeRate).toStringAsFixed(2),
        (inv.taxTotal * inv.exchangeRate).toStringAsFixed(2),
        (inv.tdsAmount * inv.exchangeRate).toStringAsFixed(2),
        inv.grandTotalInr.toStringAsFixed(2),
        paidForInvoice(inv.id).toStringAsFixed(2),
        balanceForInvoice(inv).toStringAsFixed(2),
        status,
      ].join(','));
    }
    return buf.toString();
  }

  void _importJsonMap(Map<String, dynamic> m) {
    if (m['profile'] != null) {
      profile =
          BusinessProfile.fromJson(Map<String, dynamic>.from(m['profile']));
    }
    if (m['counters'] != null) {
      final c = Map<String, dynamic>.from(m['counters']);
      _invoiceCounter = (c['invoice'] ?? 0).toInt();
      _quoteCounter = (c['quote'] ?? 0).toInt();
      _proformaCounter = (c['proforma'] ?? 0).toInt();
      _otherCounter = (c['other'] ?? 0).toInt();
    }
    customExpenseCategories = (m['customExpenseCategories'] as List? ?? [])
        .map((e) => e.toString())
        .toList();
    parties = (m['parties'] as List? ?? [])
        .map((e) => Party.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    items = (m['items'] as List? ?? [])
        .map((e) => CatalogItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    invoices = (m['invoices'] as List? ?? [])
        .map((e) => Invoice.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    payments = (m['payments'] as List? ?? [])
        .map((e) => PaymentRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    expenses = (m['expenses'] as List? ?? [])
        .map((e) => Expense.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    accounts = (m['accounts'] as List? ?? [])
        .map((e) => BankAccount.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    if (accounts.isEmpty) {
      accounts = [
        BankAccount(id: 'acc_cash', name: 'Cash in Hand', type: 'Cash'),
      ];
    }
    transfers = (m['transfers'] as List? ?? [])
        .map((e) => AccountTransfer.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    retainers = (m['retainers'] as List? ?? [])
        .map((e) => RecurringContract.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    auditLogs = (m['auditLogs'] as List? ?? [])
        .map((e) => AuditEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  bool restoreFromJson(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      _importJsonMap(decoded);
      isOnboarded = true;
      _log('DATA_RESTORED', 'Restored full backup from JSON');
      _persist();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void resetAllData() {
    _loadEmptySlate();
    isOnboarded = false;
    _persist();
    notifyListeners();
  }
}
