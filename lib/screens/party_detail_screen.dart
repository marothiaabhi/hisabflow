import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'invoice_detail_screen.dart';
import 'invoice_editor_screen.dart';
import 'parties_screen.dart';

class PartyDetailScreen extends StatelessWidget {
  final String partyId;
  const PartyDetailScreen({super.key, required this.partyId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;
    final party = store.partyById(partyId);
    if (party == null) {
      return Scaffold(
        appBar: AppBar(title: Text(s.partiesTitle)),
        body: const Center(child: Text('Party not found')),
      );
    }

    final bal = store.partyBalance(party.id);
    final isCust = party.type == PartyType.customer;
    final partyInvs =
        store.invoices.where((i) => i.partyId == party.id).toList();
    final partyPays =
        store.payments.where((p) => p.partyId == party.id).toList();

    final entries = <_LedgerRow>[];
    for (final inv in partyInvs) {
      if (inv.isCancelled) continue;
      if (!inv.docType.affectsReceivables && !inv.docType.affectsPayables) {
        continue;
      }
      entries.add(
        _LedgerRow(
          date: inv.issueDate,
          title: '${inv.docType.label(s.isHi)} • ${inv.number}',
          subtitle: inv.projectName,
          amount: inv.netPayableInr,
          isDebit: inv.docType == DocType.taxInvoice ||
              inv.docType == DocType.nonGstBill ||
              inv.docType == DocType.debitNote,
          invoiceId: inv.id,
        ),
      );
    }
    for (final p in partyPays) {
      entries.add(
        _LedgerRow(
          date: p.date,
          title: p.isIncoming ? s.paymentIn : s.paymentOut,
          subtitle:
              '${p.mode.label(s.isHi)}${p.reference.isNotEmpty ? ' • ${p.reference}' : ''}',
          amount: p.amount + p.settlementDiscount,
          isDebit: !p.isIncoming,
        ),
      );
    }
    entries.sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: Text(party.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: s.edit,
            onPressed: () =>
                showPartyEditorSheet(context, store, existing: party),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: s.delete,
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(s.t('Delete Party?', 'पार्टी हटाएँ?')),
                  content: Text(party.name),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.danger),
                      onPressed: () {
                        store.deleteParty(party.id);
                        Navigator.pop(ctx);
                        Navigator.pop(context);
                      },
                      child: Text(s.delete),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.danger),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _remindWhatsApp(context, store, party, bal),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: Text(s.sendReminder),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _recordPartyPayment(context, store, party),
                  icon: const Icon(Icons.currency_rupee_rounded, size: 18),
                  label: Text(isCust ? s.paymentIn : s.paymentOut),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InvoiceEditorScreen(
                      initialType:
                          isCust ? DocType.taxInvoice : DocType.purchaseBill,
                      initialParty: party,
                    ),
                  ),
                ),
                icon: const Icon(Icons.receipt_long_rounded, size: 17),
                label: Text(isCust
                    ? s.t('Create Bill', 'बिल बनाएँ')
                    : s.t('Purchase Bill', 'परचेज़ बिल')),
              ),
              if (isCust) ...[
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceEditorScreen(
                        initialType: DocType.quotation,
                        initialParty: party,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.request_quote_outlined, size: 17),
                  label: Text(s.t('Quotation', 'कोटेशन')),
                ),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceEditorScreen(
                        initialType: DocType.proforma,
                        initialParty: party,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 17),
                  label: Text(s.t('Proforma', 'प्रोफ़ॉर्मा')),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InfoPill(
                        text: isCust ? s.customers : s.vendors,
                        color: isCust ? AppColors.primary : AppColors.warning,
                        bgColor: isCust
                            ? AppColors.primaryLight
                            : AppColors.warningLight,
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            isCust ? s.toCollect : s.toPay,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            Fmt.inr(bal.abs()),
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: isCust
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (party.gstin.isNotEmpty)
                    Text('GSTIN: ${party.gstin}',
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600)),
                  Text(party.state,
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary)),
                  if (party.phone.isNotEmpty)
                    Text('Phone: ${party.phone}',
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textSecondary)),
                  if (party.email.isNotEmpty)
                    Text('Email: ${party.email}',
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(title: s.ledger),
          const SizedBox(height: 6),
          if (entries.isEmpty)
            EmptyState(
              icon: Icons.menu_book_outlined,
              title: s.t('No ledger entries yet', 'अभी कोई लेजर एंट्री नहीं'),
              subtitle: s.t(
                'Invoices and payments for this party appear here.',
                'इस पार्टी के सभी बिल और पेमेंट यहाँ दिखेंगे।',
              ),
            )
          else
            ...entries.map(
              (e) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  onTap: e.invoiceId != null
                      ? () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  InvoiceDetailScreen(invoiceId: e.invoiceId!),
                            ),
                          )
                      : null,
                  leading: Icon(
                    e.isDebit
                        ? Icons.receipt_long_outlined
                        : Icons.check_circle_outline_rounded,
                    color: e.isDebit ? AppColors.primary : AppColors.success,
                  ),
                  title: Text(
                    e.title,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${Fmt.date(e.date)}${e.subtitle.isNotEmpty ? ' • ${e.subtitle}' : ''}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: Text(
                    '${e.isDebit ? '+' : '-'} ${Fmt.inr(e.amount)}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color:
                          e.isDebit ? AppColors.textPrimary : AppColors.success,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _remindWhatsApp(
      BuildContext context, AppStore store, Party party, double bal) async {
    final s = store.s;
    final msg = s.isHi
        ? 'नमस्ते ${party.name},\n${store.profile.name} की ओर से विनम्र स्मरण: आपका बकाया बैलेंस ${Fmt.inr(bal.abs())} है। कृपया सुविधा अनुसार भुगतान कर दें। UPI: ${store.profile.upiId}\nधन्यवाद!'
        : 'Hi ${party.name},\nGentle reminder from ${store.profile.name}: your pending balance is ${Fmt.inr(bal.abs())}. You can pay via UPI: ${store.profile.upiId}\nThank you!';
    try {
      await SharePlus.instance.share(ShareParams(text: msg));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: msg));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.copied)));
      }
    }
  }

  void _recordPartyPayment(
      BuildContext context, AppStore store, Party party) {
    final s = store.s;
    final isCust = party.type == PartyType.customer;
    final amtCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    PaymentMode mode = PaymentMode.upi;
    String accId = store.accounts.first.id;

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
              Text(
                '${isCust ? s.paymentIn : s.paymentOut} — ${party.name}',
                style:
                    const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: s.t('Amount (₹)', 'राशि (₹)')),
              ),
              const SizedBox(height: 10),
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
              const SizedBox(height: 10),
              TextField(
                controller: refCtrl,
                decoration: InputDecoration(
                    labelText: s.t('UTR / Ref No.', 'UTR / रेफरेंस')),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                    if (amt <= 0) return;
                    store.addPayment(
                      PaymentRecord(
                        id: const Uuid().v4(),
                        isIncoming: isCust,
                        partyId: party.id,
                        partyName: party.name,
                        accountId: accId,
                        date: DateTime.now(),
                        amount: amt,
                        mode: mode,
                        reference: refCtrl.text.trim(),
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
    );
  }
}

class _LedgerRow {
  final DateTime date;
  final String title;
  final String subtitle;
  final double amount;
  final bool isDebit;
  final String? invoiceId;

  _LedgerRow({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isDebit,
    this.invoiceId,
  });
}
