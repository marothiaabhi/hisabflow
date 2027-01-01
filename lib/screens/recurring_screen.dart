import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'invoice_detail_screen.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    return Scaffold(
      appBar: AppBar(title: Text(s.recurringTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_recurring',
        onPressed: () => _openAddSheet(context, store),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.newRetainer),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
        itemCount: store.retainers.length,
        itemBuilder: (_, idx) {
          final c = store.retainers[idx];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: c.isDueNow ? AppColors.warningBorder : AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InfoPill(
                      text: c.cycle.label(s.isHi),
                      color: AppColors.primary,
                      bgColor: AppColors.primaryLight,
                    ),
                    const SizedBox(width: 6),
                    if (c.isDueNow)
                      InfoPill(
                        text: s.t('Due Soon', 'बिल बकाया'),
                        color: AppColors.warning,
                        bgColor: AppColors.warningLight,
                      ),
                    const Spacer(),
                    Switch(
                      value: c.active,
                      onChanged: (_) => store.toggleRetainerActive(c.id),
                    ),
                    IconButton(
                      tooltip: s.delete,
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 19, color: AppColors.danger),
                      onPressed: () => store.deleteRetainer(c.id),
                    ),
                  ],
                ),
                Text(
                  c.title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  '${c.partyName} • SAC ${c.hsnSac}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${Fmt.inr(c.amount)} + ${c.gstRate.toStringAsFixed(0)}% GST',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${s.t('Next due', 'अगली तारीख')}: ${Fmt.date(c.nextDueDate)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () {
                        final inv = store.generateInvoiceFromRetainer(c);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                InvoiceDetailScreen(invoiceId: inv.id),
                          ),
                        );
                      },
                      icon: const Icon(Icons.bolt_rounded, size: 17),
                      label: Text(s.generateNow),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openAddSheet(BuildContext context, AppStore store) {
    final s = store.s;
    final customers =
        store.parties.where((p) => p.type == PartyType.customer).toList();
    if (customers.isEmpty) return;

    final titleCtrl = TextEditingController();
    final sacCtrl = TextEditingController(text: '998316');
    final amtCtrl = TextEditingController(text: '25000');
    String partyId = customers.first.id;
    BillingCycle cycle = BillingCycle.monthly;
    TdsSection tds = TdsSection.none;

    showModalBottomSheet(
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
                Text(s.newRetainer,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Contract Title (e.g. Cloud AMC)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: partyId,
                  decoration: const InputDecoration(labelText: 'Client'),
                  items: customers
                      .map((p) =>
                          DropdownMenuItem(value: p.id, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => partyId = v);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amtCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Amount (₹)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: sacCtrl,
                        decoration:
                            const InputDecoration(labelText: 'SAC Code'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<BillingCycle>(
                        initialValue: cycle,
                        decoration:
                            const InputDecoration(labelText: 'Billing Cycle'),
                        items: BillingCycle.values
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.label(s.isHi)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheet(() => cycle = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<TdsSection>(
                        initialValue: tds,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'TDS'),
                        items: TdsSection.values
                            .map((t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(t.label(),
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheet(() => tds = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final p = store.partyById(partyId);
                      if (p == null || titleCtrl.text.trim().isEmpty) return;
                      store.saveRetainer(
                        RecurringContract(
                          id: const Uuid().v4(),
                          title: titleCtrl.text.trim(),
                          partyId: p.id,
                          partyName: p.name,
                          hsnSac: sacCtrl.text.trim(),
                          amount: double.tryParse(amtCtrl.text.trim()) ?? 0,
                          cycle: cycle,
                          nextDueDate: DateTime.now(),
                          tdsSection: tds,
                        ),
                      );
                      Navigator.pop(ctx);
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
}
