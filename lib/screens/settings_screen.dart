import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'backup_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _taglineCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addrCtrl;
  late TextEditingController _gstCtrl;
  late TextEditingController _panCtrl;
  late TextEditingController _lutCtrl;
  late TextEditingController _upiCtrl;
  late TextEditingController _bankCtrl;
  late TextEditingController _accCtrl;
  late TextEditingController _ifscCtrl;
  late TextEditingController _prefixCtrl;
  late TextEditingController _fyCtrl;
  late TextEditingController _termsCtrl;
  late TextEditingController _signCtrl;
  late String _state;
  late InvoiceThemeStyle _theme;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final p = context.read<AppStore>().profile;
    _nameCtrl = TextEditingController(text: p.name);
    _taglineCtrl = TextEditingController(text: p.tagline);
    _phoneCtrl = TextEditingController(text: p.phone);
    _emailCtrl = TextEditingController(text: p.email);
    _addrCtrl = TextEditingController(text: p.address);
    _gstCtrl = TextEditingController(text: p.gstin);
    _panCtrl = TextEditingController(text: p.pan);
    _lutCtrl = TextEditingController(text: p.lutNumber);
    _upiCtrl = TextEditingController(text: p.upiId);
    _bankCtrl = TextEditingController(text: p.bankName);
    _accCtrl = TextEditingController(text: p.accountNumber);
    _ifscCtrl = TextEditingController(text: p.ifscCode);
    _prefixCtrl = TextEditingController(text: p.invoicePrefix);
    _fyCtrl = TextEditingController(text: p.financialYear);
    _termsCtrl = TextEditingController(text: p.defaultTerms);
    _signCtrl = TextEditingController(text: p.signatoryName);
    _state = p.state;
    _theme = p.defaultTheme;
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _taglineCtrl, _phoneCtrl, _emailCtrl, _addrCtrl, _gstCtrl,
      _panCtrl, _lutCtrl, _upiCtrl, _bankCtrl, _accCtrl, _ifscCtrl,
      _prefixCtrl, _fyCtrl, _termsCtrl, _signCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.settingsTitle),
        actions: [
          TextButton.icon(
            onPressed: () => _save(store),
            icon: const Icon(Icons.check_rounded, size: 19),
            label: Text(s.save,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Language & PIN Lock Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.translate_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(s.language,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                      ),
                      LanguageTogglePill(store: store),
                    ],
                  ),
                  const Divider(height: 20),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.lock_outline_rounded,
                        color: AppColors.primary),
                    title: Text(s.appLock,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      store.profile.pinCode != null
                          ? s.t('PIN protection enabled', 'पिन सुरक्षा चालू है')
                          : s.t('No PIN set', 'कोई पिन सेट नहीं'),
                    ),
                    trailing: TextButton(
                      onPressed: () => _configurePin(context, store),
                      child: Text(store.profile.pinCode != null
                          ? s.t('Change / Off', 'बदलें')
                          : s.t('Set PIN', 'पिन सेट करें')),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Offline Multi-User Workspaces (Isolated Local Accounts!)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.switch_account_outlined,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.t('Offline User Workspaces',
                              'अलग यूज़र / फ़र्म खाते (ऑफ़लाइन)'),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _addWorkspaceDialog(context, store),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(s.add),
                      ),
                    ],
                  ),
                  Text(
                    s.t(
                      'Each workspace stores completely separate data with optional 4-digit PIN.',
                      'हर खाते का डेटा और 4-अंक पिन पूरी तरह अलग सेव रहता है।',
                    ),
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: store.workspaces.map((ws) {
                      final active = ws.id == store.activeWorkspaceId;
                      return ChoiceChip(
                        avatar: ws.pinCode != null
                            ? const Icon(Icons.lock_rounded, size: 14)
                            : null,
                        label: Text(ws.name),
                        selected: active,
                        onSelected: (_) => store.switchWorkspace(ws.id),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Custom Expense Categories
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.category_outlined,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.t('Custom Expense Categories',
                              'कस्टम खर्च कैटेगरी'),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _addCategoryDialog(context, store),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(s.add),
                      ),
                    ],
                  ),
                  if (store.customExpenseCategories.isEmpty)
                    Text(
                      s.t(
                        'All 11 default IT categories active. Tap + Add to create your own.',
                        '11 डिफ़ॉल्ट IT कैटेगरी चालू हैं। अपनी नई कैटेगरी जोड़ने के लिए + Add दबाएँ।',
                      ),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: store.customExpenseCategories
                          .map(
                            (c) => InputChip(
                              label: Text(c),
                              onDeleted: () => store.removeExpenseCategory(c),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Business Profile
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('Firm & GST Details', 'फ़र्म और GST विवरण'),
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    decoration:
                        InputDecoration(labelText: s.t('Firm Name', 'फ़र्म नाम')),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _taglineCtrl,
                    decoration: const InputDecoration(labelText: 'Tagline'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _gstCtrl,
                          decoration:
                              const InputDecoration(labelText: 'GSTIN'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _panCtrl,
                          decoration: const InputDecoration(labelText: 'PAN'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _lutCtrl,
                    decoration: const InputDecoration(
                        labelText: 'LUT No. (for 0% IT Export)'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: indianStates.contains(_state)
                        ? _state
                        : indianStates.first,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: s.t('State', 'राज्य')),
                    items: indianStates
                        .map((st) =>
                            DropdownMenuItem(value: st, child: Text(st)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _state = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _phoneCtrl,
                          decoration: const InputDecoration(labelText: 'Phone'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _emailCtrl,
                          decoration: const InputDecoration(labelText: 'Email'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _addrCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // UPI QR & Bank Details
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('UPI QR & Bank Account', 'UPI QR और बैंक खाता'),
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _upiCtrl,
                          decoration:
                              const InputDecoration(labelText: 'UPI ID'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      if (_upiCtrl.text.trim().isNotEmpty) ...[
                        const SizedBox(width: 10),
                        QrImageView(
                          data: Fmt.upiUri(
                            upiId: _upiCtrl.text.trim(),
                            name: _nameCtrl.text.trim(),
                            amount: 0,
                            note: 'Invoice Payment',
                          ),
                          size: 56,
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bankCtrl,
                    decoration: const InputDecoration(labelText: 'Bank Name'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _accCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Account No.'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _ifscCtrl,
                          decoration: const InputDecoration(labelText: 'IFSC'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Invoice Preferences
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('Invoice Defaults', 'बिल डिफ़ॉल्ट सेटिंग्स'),
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _prefixCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Prefix (e.g. HF)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _fyCtrl,
                          decoration: const InputDecoration(
                              labelText: 'FY (e.g. 26-27)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<InvoiceThemeStyle>(
                    initialValue: _theme,
                    decoration:
                        const InputDecoration(labelText: 'Default Theme'),
                    items: InvoiceThemeStyle.values
                        .map((t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.label(s.isHi)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _theme = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _signCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Authorized Signatory'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _termsCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Default Terms'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 5 Free Accent Color Themes
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('App Accent Theme (5 Free)', 'ऐप कलर थीम (5 मुफ़्त)'),
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(appAccentThemes.length, (i) {
                      final themeOpt = appAccentThemes[i];
                      final selected = store.accentThemeIndex == i;
                      return ChoiceChip(
                        avatar: CircleAvatar(
                          backgroundColor: themeOpt.primary,
                          radius: 8,
                        ),
                        label: Text(s.t(themeOpt.nameEn, themeOpt.nameHi)),
                        selected: selected,
                        onSelected: (_) => store.setAccentTheme(i),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Backup & Restore (with Daily 12:00 AM Auto-Backup)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.t('Backup & Auto-Backup (12:00 AM)',
                              'बैकअप और ऑटो-बैकअप (12:00 AM)'),
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Switch(
                        value: store.autoBackupEnabled,
                        onChanged: (v) => store.setAutoBackupEnabled(v),
                      ),
                    ],
                  ),
                  Text(
                    s.t(
                      'Automatically saves a local backup file daily at 12:00 AM (and on app open/resume catch-up).',
                      'रोज़ रात 12:00 बजे अपने-आप फ़ोन में बैकअप फ़ाइल सेव होती है।',
                    ),
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const BackupScreen()),
                        ),
                        icon: const Icon(Icons.backup_rounded, size: 17),
                        label: Text(s.t('Open Backup Center',
                            'बैकअप सेंटर खोलें')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: store.exportBackupJson()),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.copied)));
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: Text(s.t('Copy JSON Backup', 'JSON बैकअप कॉपी')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _restoreDialog(context, store),
                        icon: const Icon(Icons.restore_rounded, size: 17),
                        label: Text(s.t('Restore JSON', 'बैकअप रीस्टोर')),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: () => _confirmResetAll(context, store),
                        icon: const Icon(Icons.delete_forever_outlined, size: 17),
                        label: Text(s.t('Reset All Data', 'सारा डेटा रीसेट करें')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacyScreen()),
              ),
              leading: const Icon(Icons.verified_user_rounded,
                  color: AppColors.success),
              title: Text(
                s.t('Privacy Policy & Play Protect',
                    'प्राइवेसी पॉलिसी और Play Protect'),
                style: const TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                s.t('Zero internet • Zero tracking • Play Data Safety',
                    'इंटरनेट नहीं • ट्रैकिंग नहीं • डेटा सुरक्षा'),
                style: const TextStyle(fontSize: 11.5),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.offline_pin_rounded,
                        color: AppColors.success, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'KoraBill v${AppStore.appVersion} (Build ${AppStore.appBuild})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  s.t(
                    '100% Offline Mode • Play-Safe Build • Zero Ads\nStored locally: ${store.invoices.length} Bills • ${store.parties.length} Parties • ${store.items.length} Services',
                    '100% ऑफ़लाइन मोड • Play-Safe बिल्ड • कोई विज्ञापन नहीं\nलोकल डेटा: ${store.invoices.length} बिल • ${store.parties.length} पार्टी • ${store.items.length} सेवाएँ',
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _save(store),
              icon: const Icon(Icons.save_rounded),
              label: Text(s.save),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _save(AppStore store) {
    final p = store.profile;
    store.updateProfile(
      BusinessProfile(
        name: _nameCtrl.text.trim(),
        tagline: _taglineCtrl.text.trim(),
        ownerName: p.ownerName,
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        website: p.website,
        address: _addrCtrl.text.trim(),
        state: _state,
        gstin: _gstCtrl.text.trim().toUpperCase(),
        pan: _panCtrl.text.trim().toUpperCase(),
        lutNumber: _lutCtrl.text.trim().toUpperCase(),
        upiId: _upiCtrl.text.trim(),
        bankName: _bankCtrl.text.trim(),
        accountNumber: _accCtrl.text.trim(),
        ifscCode: _ifscCtrl.text.trim().toUpperCase(),
        bankBranch: p.bankBranch,
        invoicePrefix: _prefixCtrl.text.trim().toUpperCase(),
        financialYear: _fyCtrl.text.trim(),
        defaultTerms: _termsCtrl.text.trim(),
        signatoryName: _signCtrl.text.trim(),
        defaultTheme: _theme,
        pinCode: p.pinCode,
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(store.s.t('Settings saved!', 'सेटिंग्स सेव हो गईं!')),
      ),
    );
  }

  void _configurePin(BuildContext context, AppStore store) {
    final ctrl = TextEditingController(text: store.profile.pinCode ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(store.s.appLock),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(
            labelText: '4-digit PIN (leave empty to disable)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(store.s.cancel),
          ),
          FilledButton(
            onPressed: () {
              final pin = ctrl.text.trim();
              final p = store.profile;
              p.pinCode = pin.length == 4 ? pin : null;
              store.updateProfile(p);
              Navigator.pop(ctx);
            },
            child: Text(store.s.save),
          ),
        ],
      ),
    );
  }

  void _restoreDialog(BuildContext context, AppStore store) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore JSON Backup'),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'Paste backup JSON here'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(store.s.cancel),
          ),
          FilledButton(
            onPressed: () {
              final ok = store.restoreFromJson(ctrl.text.trim());
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Backup restored!' : 'Invalid JSON backup'),
                ),
              );
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  void _confirmResetAll(BuildContext context, AppStore store) {
    final s = store.s;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('Reset All Data?', 'सारा डेटा रीसेट करें?')),
        content: Text(
          s.t(
            'This permanently clears all bills, parties, services, payments, expenses, and settings stored on this device. Export a JSON backup first if needed.',
            'इससे इस फ़ोन में सेव सभी बिल, पार्टी, सेवाएँ, पेमेंट और खर्च स्थायी रूप से हट जाएँगे। ज़रूरत हो तो पहले JSON बैकअप कॉपी कर लें।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              Navigator.pop(ctx);
              store.resetAllData();
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
            child: Text(s.t('Reset Everything', 'सब रीसेट करें')),
          ),
        ],
      ),
    );
  }

  void _addWorkspaceDialog(BuildContext context, AppStore store) {
    final nameCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(store.s.t('New Offline Workspace', 'नया ऑफ़लाइन खाता')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText:
                    store.s.t('Firm / User Name *', 'फ़र्म / यूज़र नाम *'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                labelText:
                    store.s.t('Optional 4-digit PIN', 'वैकल्पिक 4-अंक पिन'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(store.s.cancel),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await store.createWorkspace(
                nameCtrl.text.trim(),
                pinCode: pinCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(store.s.save),
          ),
        ],
      ),
    );
  }

  void _addCategoryDialog(BuildContext context, AppStore store) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(store.s.t('Add Expense Category', 'नई खर्च कैटेगरी')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Hardware AMC'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(store.s.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                store.addExpenseCategory(ctrl.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: Text(store.s.add),
          ),
        ],
      ),
    );
  }
}
