import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CashBankScreen extends StatelessWidget {
  const CashBankScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.cashBankTitle),
        actions: [
          IconButton(
            tooltip: s.t('Smart Reconcile CSV', 'CSV बैंक मिलान'),
            onPressed: () => _showReconcileDialog(context, store),
            icon: const Icon(Icons.fact_check_outlined),
          ),
          IconButton(
            tooltip: s.t('Add Account', 'नया खाता'),
            onPressed: () => _showAddAccountSheet(context, store),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_cash_bank',
        onPressed: () => _showTransferSheet(context, store),
        icon: const Icon(Icons.swap_horiz_rounded),
        label: Text(s.t('Transfer', 'ट्रांसफ़र')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('Total Liquidity (Cash + Bank)', 'कुल कैश और बैंक'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 4),
                Text(
                  Fmt.inr(store.totalCashAndBank),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionHeader(title: s.t('Accounts', 'बैंक और कैश खाते')),
          const SizedBox(height: 6),
          ...store.accounts.map((acc) {
            final bal = store.accountBalance(acc.id);
            final isCash = acc.type.toLowerCase() == 'cash';
            return Card(
              margin: const EdgeInsets.only(bottom: 9),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isCash
                        ? AppColors.successLight
                        : AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isCash
                        ? Icons.account_balance_wallet_outlined
                        : Icons.account_balance_outlined,
                    color: isCash ? AppColors.success : AppColors.primary,
                  ),
                ),
                title: Text(acc.name,
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w700)),
                subtitle: Text(
                  isCash
                      ? s.t('Cash in hand', 'ऑफ़िस कैश')
                      : 'A/C ${acc.accountNumber} • ${acc.ifsc}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: Text(
                  Fmt.inr(bal),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: bal >= 0 ? AppColors.textPrimary : AppColors.danger,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          SectionHeader(
            title: s.t('Recent Payments & Transfers', 'हाल के लेन-देन'),
            actionText: s.t('CSV Match', 'CSV मिलान'),
            onAction: () => _showReconcileDialog(context, store),
          ),
          const SizedBox(height: 6),
          ...store.payments.take(15).map(
                (p) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      p.isIncoming
                          ? Icons.south_west_rounded
                          : Icons.north_east_rounded,
                      color: p.isIncoming ? AppColors.success : AppColors.danger,
                    ),
                    title: Text(
                      p.partyName,
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${p.mode.label(s.isHi)} • ${Fmt.date(p.date)}${p.invoiceNumber != null ? ' • ${p.invoiceNumber}' : ''}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Text(
                      '${p.isIncoming ? '+' : '-'} ${Fmt.inr(p.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: p.isIncoming
                            ? AppColors.success
                            : AppColors.danger,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  void _showAddAccountSheet(BuildContext context, AppStore store) {
    final nameCtrl = TextEditingController();
    final accCtrl = TextEditingController();
    final ifscCtrl = TextEditingController();
    final upiCtrl = TextEditingController();
    final openCtrl = TextEditingController(text: '0');
    String type = 'Bank';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add Bank / Cash Account',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Bank', label: Text('Bank')),
                  ButtonSegment(value: 'Cash', label: Text('Cash')),
                  ButtonSegment(value: 'UPI Wallet', label: Text('UPI')),
                ],
                selected: {type},
                onSelectionChanged: (v) => setSheet(() => type = v.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Account Name'),
              ),
              const SizedBox(height: 8),
              if (type != 'Cash') ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: accCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Account No.'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: ifscCtrl,
                        decoration: const InputDecoration(labelText: 'IFSC'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: upiCtrl,
                  decoration: const InputDecoration(labelText: 'UPI ID'),
                ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: openCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Opening Balance (₹)'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    store.addBankAccount(
                      BankAccount(
                        id: const Uuid().v4(),
                        name: nameCtrl.text.trim(),
                        type: type,
                        accountNumber: accCtrl.text.trim(),
                        ifsc: ifscCtrl.text.trim(),
                        upiId: upiCtrl.text.trim(),
                        openingBalance:
                            double.tryParse(openCtrl.text.trim()) ?? 0,
                      ),
                    );
                    Navigator.pop(ctx);
                  },
                  child: Text(store.s.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTransferSheet(BuildContext context, AppStore store) {
    if (store.accounts.length < 2) return;
    String fromId = store.accounts[0].id;
    String toId = store.accounts[1].id;
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Contra / Inter-Account Transfer',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: fromId,
                decoration: const InputDecoration(labelText: 'From Account'),
                items: store.accounts
                    .map((a) =>
                        DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setSheet(() => fromId = v);
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: toId,
                decoration: const InputDecoration(labelText: 'To Account'),
                items: store.accounts
                    .map((a) =>
                        DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setSheet(() => toId = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                    if (amt <= 0 || fromId == toId) return;
                    store.addTransfer(
                      AccountTransfer(
                        id: const Uuid().v4(),
                        fromAccountId: fromId,
                        toAccountId: toId,
                        amount: amt,
                        date: DateTime.now(),
                        note: noteCtrl.text.trim(),
                      ),
                    );
                    Navigator.pop(ctx);
                  },
                  child: Text(store.s.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReconcileDialog(BuildContext context, AppStore store) {
    final csvCtrl = TextEditingController(
      text: '2026-12-28,Narmada Healthcare,71390\n2026-12-29,Verma Logistics,84220',
    );
    List<String> matches = [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Smart Bank Statement Matcher',
              style: TextStyle(fontSize: 16)),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paste CSV lines (date, party/description, amount):',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: csvCtrl,
                  maxLines: 4,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 10),
                if (matches.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: matches
                          .map((m) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 2),
                                child: Text(m,
                                    style: const TextStyle(fontSize: 11.5)),
                              ))
                          .toList(),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: () {
                final lines = csvCtrl.text.trim().split('\n');
                final out = <String>[];
                for (final l in lines) {
                  final parts = l.split(',');
                  if (parts.length < 3) continue;
                  final desc = parts[1].trim().toLowerCase();
                  final amt = double.tryParse(parts[2].trim()) ?? 0;
                  final hit = store.invoices.where((inv) {
                    if (inv.isCancelled || !inv.docType.affectsReceivables) {
                      return false;
                    }
                    final bal = store.balanceForInvoice(inv);
                    return (bal - amt).abs() < 200 ||
                        inv.partyName.toLowerCase().contains(desc);
                  }).toList();
                  if (hit.isNotEmpty) {
                    out.add('MATCH: ${parts[1].trim()} ₹${amt.toStringAsFixed(0)} → ${hit.first.number}');
                  } else {
                    out.add('UNMATCHED: ${parts[1].trim()} ₹${amt.toStringAsFixed(0)}');
                  }
                }
                setDlg(() => matches = out);
              },
              child: const Text('Match Invoices'),
            ),
          ],
        ),
      ),
    );
  }
}
