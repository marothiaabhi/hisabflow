import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/contacts_service.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'invoice_editor_screen.dart';
import 'party_detail_screen.dart';

class PartiesScreen extends StatefulWidget {
  const PartiesScreen({super.key});

  @override
  State<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends State<PartiesScreen> {
  PartyType? _filter;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    final list = store.parties.where((p) {
      if (_filter != null && p.type != _filter) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return p.name.toLowerCase().contains(q) ||
            p.phone.toLowerCase().contains(q) ||
            p.gstin.toLowerCase().contains(q) ||
            p.state.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.partiesTitle),
        actions: [
          IconButton(
            tooltip: s.t('Sync Phone Contacts', 'फ़ोन कॉन्टैक्ट्स जोड़ें'),
            onPressed: () =>
                ContactsService.showDisclosureAndSync(context, store),
            icon: const Icon(Icons.contacts_rounded),
          ),
          LanguageTogglePill(store: store),
          const SizedBox(width: 12),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_parties',
        onPressed: () => showPartyEditorSheet(context, store),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(s.addParty),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.successBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.toCollect,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              Fmt.inr(store.totalReceivables),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.dangerBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.toPay,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.danger,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              Fmt.inr(store.totalPayables),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  decoration: InputDecoration(
                    hintText: s.t('Search client, vendor, GSTIN...',
                        'क्लाइंट, वेंडर या GSTIN खोजें...'),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: Text(s.all),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(s.customers),
                      selected: _filter == PartyType.customer,
                      onSelected: (_) =>
                          setState(() => _filter = PartyType.customer),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(s.vendors),
                      selected: _filter == PartyType.vendor,
                      onSelected: (_) =>
                          setState(() => _filter = PartyType.vendor),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: list.isEmpty
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      EmptyState(
                        icon: Icons.people_outline_rounded,
                        title: s.t('No parties added yet',
                            'अभी कोई पार्टी नहीं जोड़ी'),
                        subtitle: s.t(
                          'Sync all phone contacts in 1 tap or add a customer/vendor manually to create instant GST bills.',
                          '1 टैप में फ़ोन के सारे कॉन्टैक्ट्स जोड़ें या नई पार्टी बनाकर तुरंत GST बिल बनाएँ।',
                        ),
                        actionLabel: s.addParty,
                        onAction: () => showPartyEditorSheet(context, store),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => ContactsService.showDisclosureAndSync(
                            context, store),
                        icon: const Icon(Icons.contacts_rounded, size: 18),
                        label: Text(
                          s.t('Sync All Phone Contacts',
                              'फ़ोन कॉन्टैक्ट्स ऑटो-सिंक करें'),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    key: const PageStorageKey('parties_list_scroll'),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
                    itemCount: list.length,
                    itemBuilder: (_, idx) {
                      final p = list[idx];
                      final bal = store.partyBalance(p.id);
                      final isCust = p.type == PartyType.customer;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 9),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PartyDetailScreen(partyId: p.id),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: isCust
                                          ? AppColors.primaryLight
                                          : AppColors.warningLight,
                                      child: Text(
                                        p.name.isNotEmpty
                                            ? p.name[0].toUpperCase()
                                            : 'P',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: isCust
                                              ? AppColors.primary
                                              : AppColors.warning,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          Text(
                                            '${p.phone.isNotEmpty ? '${p.phone} • ' : ''}${isCust ? s.customers : s.vendors}${p.gstin.isNotEmpty ? ' • GST' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          Fmt.inr(bal.abs()),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: bal <= 0.5
                                                ? AppColors.textMuted
                                                : (isCust
                                                    ? AppColors.success
                                                    : AppColors.danger),
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                        Text(
                                          bal <= 0.5
                                              ? s.t('Settled', 'बराबर')
                                              : (isCust
                                                  ? s.toCollect
                                                  : s.toPay),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const Divider(height: 1),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextButton.icon(
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                        ),
                                        onPressed: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => InvoiceEditorScreen(
                                              initialType: isCust
                                                  ? DocType.taxInvoice
                                                  : DocType.purchaseBill,
                                              initialParty: p,
                                            ),
                                          ),
                                        ),
                                        icon: const Icon(
                                            Icons.receipt_long_rounded,
                                            size: 16),
                                        label: Text(
                                          isCust
                                              ? s.t('Create Bill', 'बिल बनाएँ')
                                              : s.t('Purchase Bill',
                                                  'परचेज़ बिल'),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ),
                                    if (isCust)
                                      Expanded(
                                        child: TextButton.icon(
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 4),
                                          ),
                                          onPressed: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  InvoiceEditorScreen(
                                                initialType: DocType.quotation,
                                                initialParty: p,
                                              ),
                                            ),
                                          ),
                                          icon: const Icon(
                                              Icons.request_quote_outlined,
                                              size: 16),
                                          label: Text(
                                            s.t('Quotation', 'कोटेशन'),
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

Future<Party?> showPartyEditorSheet(
  BuildContext context,
  AppStore store, {
  Party? existing,
  PartyType defaultType = PartyType.customer,
}) {
  return Navigator.push<Party>(
    context,
    MaterialPageRoute(
      builder: (_) => PartyEditorScreen(
        existing: existing,
        defaultType: defaultType,
      ),
    ),
  );
}

class PartyEditorScreen extends StatefulWidget {
  final Party? existing;
  final PartyType defaultType;

  const PartyEditorScreen({
    super.key,
    this.existing,
    this.defaultType = PartyType.customer,
  });

  @override
  State<PartyEditorScreen> createState() => _PartyEditorScreenState();
}

class _PartyEditorScreenState extends State<PartyEditorScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _contactCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _gstCtrl;
  late final TextEditingController _addrCtrl;
  late final TextEditingController _openBalCtrl;
  late final TextEditingController _termCtrl;
  late PartyType _type;
  late String _state;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final store = context.read<AppStore>();
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _contactCtrl = TextEditingController(text: e?.contactPerson ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _gstCtrl = TextEditingController(text: e?.gstin ?? '');
    _addrCtrl = TextEditingController(text: e?.address ?? '');
    _openBalCtrl = TextEditingController(
      text: e == null || e.openingBalance == 0
          ? ''
          : e.openingBalance.toStringAsFixed(0),
    );
    _termCtrl = TextEditingController(text: '${e?.paymentTermDays ?? 15}');
    _type = e?.type ?? widget.defaultType;
    _state = (e != null && indianStates.contains(e.state))
        ? e.state
        : store.profile.state;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _gstCtrl.dispose();
    _addrCtrl.dispose();
    _openBalCtrl.dispose();
    _termCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit
            ? s.t('Edit Party', 'पार्टी बदलें')
            : s.t('Add Customer / Vendor', 'नई पार्टी जोड़ें')),
        actions: [
          TextButton.icon(
            onPressed: () => _save(store),
            icon: const Icon(Icons.check_rounded, size: 18),
            label: Text(s.save),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SegmentedButton<PartyType>(
            segments: [
              ButtonSegment(
                value: PartyType.customer,
                icon: const Icon(Icons.person_outline_rounded, size: 18),
                label: Text(s.customers),
              ),
              ButtonSegment(
                value: PartyType.vendor,
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: Text(s.vendors),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (v) => setState(() => _type = v.first),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: s.t(
                        'Company / Party Name *',
                        'कंपनी / पार्टी नाम *',
                      ),
                      prefixIcon: const Icon(Icons.business_outlined, size: 19),
                      errorText: _nameError,
                    ),
                    onChanged: (_) {
                      if (_nameError != null) setState(() => _nameError = null);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _contactCtrl,
                          decoration: InputDecoration(
                            labelText:
                                s.t('Contact Person', 'संपर्क व्यक्ति'),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText:
                                s.t('Phone / WhatsApp', 'फ़ोन / WhatsApp'),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _gstCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: s.t(
                        'GSTIN (auto-selects State)',
                        'GSTIN (राज्य अपने-आप चुनेगा)',
                      ),
                      isDense: true,
                      prefixIcon:
                          const Icon(Icons.verified_outlined, size: 18),
                    ),
                    onChanged: (v) {
                      final st = GstHelper.stateFromGstin(v);
                      if (st != null && mounted) {
                        setState(() => _state = st);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: indianStates.contains(_state)
                        ? _state
                        : store.profile.state,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: s.t('State / Place of Supply', 'राज्य'),
                      isDense: true,
                    ),
                    items: indianStates
                        .map((st) =>
                            DropdownMenuItem(value: st, child: Text(st)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _state = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _openBalCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText:
                                s.t('Opening Bal (₹)', 'ओपनिंग बैलेंस (₹)'),
                            hintText: '0',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _termCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                s.t('Credit Days', 'क्रेडिट दिन'),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _addrCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: s.t('Billing Address', 'बिलिंग पता'),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _save(store),
              icon: const Icon(Icons.save_rounded, size: 19),
              label: Text(
                isEdit
                    ? s.t('Update Party', 'पार्टी अपडेट करें')
                    : s.t('Save Party', 'पार्टी सेव करें'),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _save(AppStore store) {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() {
        _nameError = store.s
            .t('Please enter party name', 'कृपया पार्टी का नाम लिखें');
      });
      return;
    }
    final party = Party(
      id: widget.existing?.id ?? const Uuid().v4(),
      name: name,
      contactPerson: _contactCtrl.text.trim(),
      type: _type,
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      gstin: _gstCtrl.text.trim().toUpperCase(),
      state: _state,
      address: _addrCtrl.text.trim(),
      openingBalance: double.tryParse(_openBalCtrl.text.trim()) ?? 0,
      paymentTermDays: int.tryParse(_termCtrl.text.trim()) ?? 15,
    );
    store.saveParty(party);
    Navigator.pop(context, party);
  }
}
