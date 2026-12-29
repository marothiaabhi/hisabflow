import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/pdf_service.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'invoice_editor_screen.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final String invoiceId;
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  InvoiceThemeStyle? _theme;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;
    final matches = store.invoices.where((e) => e.id == widget.invoiceId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(s.billsTitle)),
        body: Center(child: Text(s.t('Bill not found', 'बिल नहीं मिला'))),
      );
    }

    final inv = matches.first;
    final party = store.partyById(inv.partyId);
    final style = _theme ?? store.profile.defaultTheme;
    final paid = store.paidForInvoice(inv.id);
    final bal = store.balanceForInvoice(inv);
    final st = store.statusOfInvoice(inv);
    final interState = inv.isInterState(store.profile.state);
    final invPayments =
        store.payments.where((p) => p.invoiceId == inv.id).toList();

    final Color headerBg = switch (style) {
      InvoiceThemeStyle.classicIndigo => AppColors.primaryDark,
      InvoiceThemeStyle.modernExecutive => AppColors.accent,
      InvoiceThemeStyle.minimalGst => AppColors.surface,
      InvoiceThemeStyle.thermal80 => Colors.black87,
    };
    final bool darkHeader = style != InvoiceThemeStyle.minimalGst;

    return Scaffold(
      appBar: AppBar(
        title: Text(inv.number, style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: s.edit,
            onPressed: inv.isCancelled
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InvoiceEditorScreen(
                          initialType: inv.docType,
                          existing: inv,
                        ),
                      ),
                    ),
            icon: const Icon(Icons.edit_outlined, size: 21),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => _handleMenu(context, store, inv, v),
            itemBuilder: (_) => [
              if (inv.docType == DocType.quotation ||
                  inv.docType == DocType.proforma ||
                  inv.docType == DocType.deliveryChallan)
                PopupMenuItem(
                  value: 'to_invoice',
                  child: Text(s.t('Convert to Tax Invoice',
                      'GST टैक्स बिल में बदलें')),
                ),
              if (inv.docType == DocType.quotation)
                PopupMenuItem(
                  value: 'to_proforma',
                  child: Text(
                      s.t('Convert to Proforma', 'प्रोफ़ॉर्मा बिल में बदलें')),
                ),
              if (inv.docType == DocType.taxInvoice)
                PopupMenuItem(
                  value: 'to_cn',
                  child: Text(
                      s.t('Issue Credit Note', 'क्रेडिट नोट बनाएँ')),
                ),
              PopupMenuItem(
                value: 'duplicate',
                child: Text(s.duplicate),
              ),
              if (!inv.isCancelled)
                PopupMenuItem(
                  value: 'cancel',
                  child: Text(
                    s.markCancelled,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _shareWhatsApp(context, store, inv, bal),
                  icon: const Icon(Icons.share_rounded, size: 17),
                  label: Text(s.whatsappShare),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _printPdf(store, inv, paid, style, party),
                  icon: const Icon(Icons.print_outlined, size: 17),
                  label: Text(s.printPdf),
                ),
              ),
              if (!inv.isCancelled &&
                  (inv.docType.affectsReceivables ||
                      inv.docType.affectsPayables) &&
                  bal > 1) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        _showPaymentSheet(context, store, inv, bal),
                    icon: const Icon(Icons.currency_rupee_rounded, size: 17),
                    label: Text(s.t('Pay', 'पेमेंट')),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // 4 Invoice Theme Switcher (All Free!)
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: InvoiceThemeStyle.values.map((t) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(t.label(s.isHi)),
                    selected: style == t,
                    onSelected: (_) => setState(() => _theme = t),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Live Rendered Invoice Card
          Container(
            width: style == InvoiceThemeStyle.thermal80 ? 320 : double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Invoice Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: headerBg,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(13),
                    ),
                    border: darkHeader
                        ? null
                        : const Border(
                            bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.profile.name,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: darkHeader
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'GSTIN: ${store.profile.gstin}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: darkHeader
                                    ? Colors.white70
                                    : AppColors.textSecondary,
                              ),
                            ),
                            if (inv.isExportLut &&
                                store.profile.lutNumber.isNotEmpty)
                              Text(
                                'LUT: ${store.profile.lutNumber}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: darkHeader
                                      ? Colors.white70
                                      : AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            inv.docType.label(s.isHi).toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: darkHeader
                                  ? Colors.white70
                                  : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          StatusBadge(status: st, s: s),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bill To + Dates
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.t('BILL TO', 'ग्राहक / पार्टी'),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textMuted,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  inv.partyName,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (inv.partyGstin.isNotEmpty)
                                  Text(
                                    'GSTIN: ${inv.partyGstin}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                Text(
                                  inv.placeOfSupply,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${s.t('Date', 'दिनांक')}: ${Fmt.date(inv.issueDate)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '${s.t('Due', 'देय')}: ${Fmt.date(inv.dueDate)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (inv.poNumber.isNotEmpty)
                                Text(
                                  'PO: ${inv.poNumber}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      if (inv.projectName.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${s.t('Project', 'प्रोजेक्ट')}: ${inv.projectName}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Divider(),
                      const SizedBox(height: 8),

                      // Items
                      ...inv.items.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.name,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (e.description.isNotEmpty)
                                      Text(
                                        e.description,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    Text(
                                      'SAC/HSN ${e.hsnSac} • ${e.qty} ${e.unit} × ${Fmt.currency(e.rate, inv.currencySymbol)}${e.discountPercent > 0 ? ' (-${e.discountPercent}%)' : ''}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                Fmt.currency(
                                  inv.isExportLut
                                      ? e.taxableValue
                                      : e.lineTotal,
                                  inv.currencySymbol,
                                ),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(),
                      const SizedBox(height: 8),

                      // Totals
                      _row(s.subtotal,
                          Fmt.currency(inv.taxableValue, inv.currencySymbol)),
                      if (inv.taxTotal > 0 && interState)
                        _row('IGST',
                            Fmt.currency(inv.taxTotal, inv.currencySymbol)),
                      if (inv.taxTotal > 0 && !interState) ...[
                        _row(
                            'CGST',
                            Fmt.currency(
                                inv.taxTotal / 2, inv.currencySymbol)),
                        _row(
                            'SGST',
                            Fmt.currency(
                                inv.taxTotal / 2, inv.currencySymbol)),
                      ],
                      if (inv.tdsAmount > 0)
                        _row(
                          '${s.tdsDeducted} (${inv.tdsSection.rate}%)',
                          '- ${Fmt.currency(inv.tdsAmount, inv.currencySymbol)}',
                          color: AppColors.info,
                        ),
                      const Divider(height: 16),
                      _row(
                        s.netReceivable,
                        Fmt.currency(inv.netPayable, inv.currencySymbol,
                            decimals: inv.currency != 'INR'),
                        bold: true,
                        color: AppColors.primaryDark,
                      ),
                      if (inv.currency != 'INR')
                        _row(
                          s.t('INR Equivalent', 'INR मूल्य'),
                          Fmt.inr(inv.netPayableInr),
                          color: AppColors.textSecondary,
                        ),
                      if (paid > 0) ...[
                        const SizedBox(height: 4),
                        _row(s.amountPaid, Fmt.inr(paid),
                            color: AppColors.success),
                        _row(s.balanceDue, Fmt.inr(bal),
                            bold: true, color: AppColors.danger),
                      ],
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          '${s.t('In Words', 'शब्दों में')}: ${GstHelper.amountInWords(inv.netPayable, currency: inv.currency)}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),

                      // Live UPI QR Payment Block
                      if (store.profile.upiId.isNotEmpty &&
                          inv.currency == 'INR' &&
                          !inv.isCancelled) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: QrImageView(
                                  data: Fmt.upiUri(
                                    upiId: store.profile.upiId,
                                    name: store.profile.name,
                                    amount: bal > 0 ? bal : inv.netPayable,
                                    note: inv.number,
                                  ),
                                  size: 82,
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.scanToPay,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'UPI: ${store.profile.upiId}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${store.profile.bankName} • ${store.profile.ifscCode}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      'A/C: ${store.profile.accountNumber}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Payment History linked to this bill
          if (invPayments.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionHeader(
                title: s.t('Payment History', 'पेमेंट इतिहास')),
            ...invPayments.map(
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
                    Fmt.inr(p.amount),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${p.mode.label(s.isHi)} • ${Fmt.date(p.date)}${p.reference.isNotEmpty ? ' • ${p.reference}' : ''}',
                  ),
                  trailing: p.settlementDiscount > 0
                      ? InfoPill(
                          text: 'Disc ${Fmt.inr(p.settlementDiscount)}',
                          color: AppColors.warning,
                          bgColor: AppColors.warningLight,
                        )
                      : null,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: TextStyle(
              fontSize: bold ? 14 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: color ?? AppColors.textSecondary,
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 15.5 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: color ?? AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printPdf(AppStore store, Invoice inv, double paid,
      InvoiceThemeStyle style, Party? party) async {
    final bytes = await PdfService.buildInvoicePdf(
      profile: store.profile,
      invoice: inv,
      paidAmount: paid,
      style: style,
      party: party,
    );
    await Printing.layoutPdf(
      name: '${inv.number.replaceAll('/', '_')}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  Future<void> _shareWhatsApp(
      BuildContext context, AppStore store, Invoice inv, double bal) async {
    final s = store.s;
    final msg = s.isHi
        ? 'नमस्ते ${inv.partyName},\n${store.profile.name} की ओर से बिल विवरण:\nबिल नं.: ${inv.number}\nकुल राशि: ${Fmt.currency(inv.netPayable, inv.currencySymbol)}\nबकाया: ${Fmt.inr(bal)}\nUPI: ${store.profile.upiId}\nधन्यवाद!'
        : 'Hi ${inv.partyName},\nInvoice summary from ${store.profile.name}:\nInvoice No.: ${inv.number}\nNet Payable: ${Fmt.currency(inv.netPayable, inv.currencySymbol)}\nBalance Due: ${Fmt.inr(bal)}\nUPI ID: ${store.profile.upiId}\nThank you!';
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

  void _showPaymentSheet(
      BuildContext context, AppStore store, Invoice inv, double bal) {
    final s = store.s;
    final amtCtrl = TextEditingController(text: bal.toStringAsFixed(0));
    final discCtrl = TextEditingController(text: '0');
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
                '${s.recordPayment} — ${inv.number}',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amtCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.t('Amount (₹)', 'राशि (₹)'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: discCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.t('Pay-in Discount', 'सेटलमेंट छूट'),
                      ),
                    ),
                  ),
                ],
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
                  labelText: s.t('UTR / Transaction Ref', 'UTR / रेफरेंस नं.'),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                    final disc = double.tryParse(discCtrl.text.trim()) ?? 0;
                    if (amt <= 0 && disc <= 0) return;
                    store.addPayment(
                      PaymentRecord(
                        id: const Uuid().v4(),
                        isIncoming: !inv.docType.isPurchaseLike,
                        partyId: inv.partyId,
                        partyName: inv.partyName,
                        invoiceId: inv.id,
                        invoiceNumber: inv.number,
                        accountId: accId,
                        date: DateTime.now(),
                        amount: amt,
                        settlementDiscount: disc,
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

  void _handleMenu(
      BuildContext context, AppStore store, Invoice inv, String action) {
    if (action == 'to_invoice') {
      final created = store.convertDocument(inv, DocType.taxInvoice);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: created.id),
        ),
      );
    } else if (action == 'to_proforma') {
      final created = store.convertDocument(inv, DocType.proforma);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: created.id),
        ),
      );
    } else if (action == 'to_cn') {
      final created = store.convertDocument(inv, DocType.creditNote);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: created.id),
        ),
      );
    } else if (action == 'duplicate') {
      final created = store.convertDocument(inv, inv.docType);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: created.id),
        ),
      );
    } else if (action == 'cancel') {
      store.cancelInvoice(inv.id);
    }
  }
}
