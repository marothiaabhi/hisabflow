import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String? _selectedCat;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    final list = store.expenses
        .where((e) => _selectedCat == null || e.category == _selectedCat)
        .toList();
    final total = list.fold(0.0, (sum, e) => sum + e.totalAmount);
    final totalItc = list.fold(0.0, (sum, e) => sum + e.gstAmount);

    return Scaffold(
      appBar: AppBar(title: Text(s.expensesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_expenses',
        onPressed: () => _openExpenseSheet(context, store),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.addExpense),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.dangerBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.t('Total Expenses', 'कुल खर्च'),
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.danger)),
                            Text(Fmt.inr(total),
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.danger)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.successBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.t('GST ITC Claimable', 'GST ITC क्रेडिट'),
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.success)),
                            Text(Fmt.inr(totalItc),
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.success)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(s.all),
                          selected: _selectedCat == null,
                          onSelected: (_) =>
                              setState(() => _selectedCat = null),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      ...store.allExpenseCategories.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: _selectedCat == cat,
                            onSelected: (_) =>
                                setState(() => _selectedCat = cat),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
              itemCount: list.length,
              itemBuilder: (_, idx) {
                final e = list[idx];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => _openExpenseSheet(context, store, existing: e),
                    leading: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.outbound_outlined,
                          color: AppColors.danger, size: 20),
                    ),
                    title: Text(
                      e.title,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${e.category} • ${Fmt.date(e.date)}${e.hasGst ? ' • ITC ${Fmt.inr(e.gstAmount)}' : ''}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          Fmt.inr(e.totalAmount),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.danger,
                          ),
                        ),
                        Text(
                          e.mode.label(s.isHi),
                          style: const TextStyle(
                              fontSize: 10.5, color: AppColors.textMuted),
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

  void _openExpenseSheet(BuildContext context, AppStore store,
      {Expense? existing}) {
    final s = store.s;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final vendorCtrl = TextEditingController(text: existing?.vendorName ?? '');
    final amtCtrl = TextEditingController(
        text: (existing?.amount ?? 0).toStringAsFixed(0));
    String category = existing?.category ?? store.allExpenseCategories.first;
    bool hasGst = existing?.hasGst ?? true;
    double gstRate = existing?.gstRate ?? 18;
    PaymentMode mode = existing?.mode ?? PaymentMode.bankTransfer;
    String accId = existing?.accountId ?? store.accounts.first.id;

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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        existing == null ? s.addExpense : s.edit,
                        style: const TextStyle(
                            fontSize: 16.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (existing != null)
                      IconButton(
                        onPressed: () {
                          store.deleteExpense(existing.id);
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.danger),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: store.allExpenseCategories.contains(category)
                      ? category
                      : store.allExpenseCategories.last,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s.t('Category', 'कैटेगरी')),
                  items: store.allExpenseCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => category = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleCtrl,
                  decoration:
                      InputDecoration(labelText: s.t('Description', 'खर्च का विवरण')),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amtCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: s.t('Base Amount (₹)', 'मूल राशि (₹)')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: vendorCtrl,
                        decoration:
                            InputDecoration(labelText: s.t('Vendor', 'वेंडर')),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.t('GST Bill (ITC Eligible)',
                      'GST बिल (ITC क्रेडिट मिलेगा)')),
                  value: hasGst,
                  onChanged: (v) => setSheet(() => hasGst = v),
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<PaymentMode>(
                        initialValue: mode,
                        decoration:
                            InputDecoration(labelText: s.t('Mode', 'माध्यम')),
                        items: PaymentMode.values
                            .map((m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(m.label(s.isHi)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheet(() => mode = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: accId,
                        decoration:
                            InputDecoration(labelText: s.t('Account', 'खाता')),
                        items: store.accounts
                            .map((a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(a.name,
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheet(() => accId = v);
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
                      final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                      if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
                      store.saveExpense(
                        Expense(
                          id: existing?.id ?? const Uuid().v4(),
                          category: category,
                          title: titleCtrl.text.trim(),
                          date: existing?.date ?? DateTime.now(),
                          amount: amt,
                          hasGst: hasGst,
                          gstRate: gstRate,
                          mode: mode,
                          accountId: accId,
                          vendorName: vendorCtrl.text.trim(),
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
