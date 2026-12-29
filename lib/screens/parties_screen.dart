import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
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
            child: ListView.builder(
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
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13)),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PartyDetailScreen(partyId: p.id),
                      ),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: isCust
                          ? AppColors.primaryLight
                          : AppColors.warningLight,
                      child: Text(
                        p.name.isNotEmpty ? p.name[0].toUpperCase() : 'P',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: isCust
                              ? AppColors.primary
                              : AppColors.warning,
                        ),
                      ),
                    ),
                    title: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    subtitle: Text(
                      '${isCust ? s.customers : s.vendors} • ${p.state.split(' (').first}${p.gstin.isNotEmpty ? ' • GST' : ''}',
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          Fmt.inr(bal.abs()),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: bal <= 0.5
                                ? AppColors.textMuted
                                : (isCust
                                    ? AppColors.success
                                    : AppColors.danger),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          bal <= 0.5
                              ? s.t('Settled', 'बराबर')
                              : (isCust ? s.toCollect : s.toPay),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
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
  final s = store.s;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final contactCtrl =
      TextEditingController(text: existing?.contactPerson ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  final emailCtrl = TextEditingController(text: existing?.email ?? '');
  final gstCtrl = TextEditingController(text: existing?.gstin ?? '');
  final addrCtrl = TextEditingController(text: existing?.address ?? '');
  final openBalCtrl = TextEditingController(
    text: (existing?.openingBalance ?? 0).toStringAsFixed(0),
  );
  PartyType type = existing?.type ?? defaultType;
  String state = existing?.state ?? store.profile.state;

  return showModalBottomSheet<Party>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? s.addParty : s.edit,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              SegmentedButton<PartyType>(
                segments: [
                  ButtonSegment(
                      value: PartyType.customer, label: Text(s.customers)),
                  ButtonSegment(
                      value: PartyType.vendor, label: Text(s.vendors)),
                ],
                selected: {type},
                onSelectionChanged: (v) => setSheet(() => type = v.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: s.t('Company / Party Name', 'कंपनी / पार्टी नाम')),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: contactCtrl,
                      decoration: InputDecoration(
                          labelText: s.t('Contact Person', 'संपर्क व्यक्ति')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                          labelText: s.t('Phone / WhatsApp', 'फ़ोन / WhatsApp')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: gstCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'GSTIN'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: openBalCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.t('Opening Bal (₹)', 'ओपनिंग बैलेंस'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: indianStates.contains(state)
                    ? state
                    : store.profile.state,
                isExpanded: true,
                decoration: InputDecoration(labelText: s.t('State', 'राज्य')),
                items: indianStates
                    .map((st) => DropdownMenuItem(value: st, child: Text(st)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setSheet(() => state = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: addrCtrl,
                decoration: InputDecoration(labelText: s.t('Address', 'पता')),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    final party = Party(
                      id: existing?.id ?? const Uuid().v4(),
                      name: nameCtrl.text.trim(),
                      contactPerson: contactCtrl.text.trim(),
                      type: type,
                      phone: phoneCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      gstin: gstCtrl.text.trim().toUpperCase(),
                      state: state,
                      address: addrCtrl.text.trim(),
                      openingBalance:
                          double.tryParse(openBalCtrl.text.trim()) ?? 0,
                      paymentTermDays: existing?.paymentTermDays ?? 15,
                    );
                    store.saveParty(party);
                    Navigator.pop(ctx, party);
                  },
                  child: Text(s.save),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
