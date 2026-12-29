import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'invoice_detail_screen.dart';
import 'parties_screen.dart';

class InvoiceEditorScreen extends StatefulWidget {
  final DocType initialType;
  final Invoice? existing;
  const InvoiceEditorScreen({
    super.key,
    required this.initialType,
    this.existing,
  });

  @override
  State<InvoiceEditorScreen> createState() => _InvoiceEditorScreenState();
}

class _InvoiceEditorScreenState extends State<InvoiceEditorScreen> {
  final _uuid = const Uuid();
  late DocType _docType;
  late String _docNumber;
  late DateTime _issueDate;
  late DateTime _dueDate;
  Party? _party;
  late String _placeOfSupply;
  String _currency = 'INR';
  double _fxRate = 1.0;
  bool _isExportLut = false;
  TdsSection _tdsSection = TdsSection.none;
  bool _roundOff = true;
  double _extraDiscount = 0;

  final _projectCtrl = TextEditingController();
  final _poCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _termsCtrl = TextEditingController();
  final _extraDiscCtrl = TextEditingController(text: '0');
  final _fxCtrl = TextEditingController(text: '1.0');
  final _initialPayCtrl = TextEditingController();
  PaymentMode _initialMode = PaymentMode.upi;

  List<InvoiceItem> _items = [];
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final store = context.read<AppStore>();
    final ex = widget.existing;
    if (ex != null) {
      _docType = ex.docType;
      _docNumber = ex.number;
      _issueDate = ex.issueDate;
      _dueDate = ex.dueDate;
      _party = store.partyById(ex.partyId);
      _placeOfSupply = ex.placeOfSupply;
      _currency = ex.currency;
      _fxRate = ex.exchangeRate;
      _fxCtrl.text = ex.exchangeRate.toString();
      _isExportLut = ex.isExportLut;
      _tdsSection = ex.tdsSection;
      _roundOff = ex.roundOffEnabled;
      _extraDiscount = ex.extraDiscount;
      _extraDiscCtrl.text = ex.extraDiscount.toStringAsFixed(0);
      _projectCtrl.text = ex.projectName;
      _poCtrl.text = ex.poNumber;
      _notesCtrl.text = ex.notes;
      _termsCtrl.text = ex.terms;
      _items = ex.items.map((e) => e.copyWith()).toList();
    } else {
      _docType = widget.initialType;
      _docNumber = store.nextDocNumber(_docType);
      _issueDate = DateTime.now();
      _dueDate = DateTime.now().add(const Duration(days: 15));
      _placeOfSupply = store.profile.state;
      _termsCtrl.text = store.profile.defaultTerms;
      final candidates = store.parties.where((p) =>
          _docType.isPurchaseLike
              ? p.type == PartyType.vendor
              : p.type == PartyType.customer);
      if (candidates.isNotEmpty) {
        _party = candidates.first;
        _placeOfSupply = _party!.state;
        _isExportLut = _party!.state.contains('Export');
      }
      if (store.items.isNotEmpty) {
        final it = store.items.first;
        _items = [
          InvoiceItem(
            itemId: it.id,
            name: it.name,
            description: it.description,
            hsnSac: it.hsnSac,
            qty: 1,
            unit: it.unit,
            rate: it.salePrice,
            gstRate: _isExportLut ? 0 : it.gstRate,
            purchaseCost: it.purchasePrice,
          ),
        ];
      }
    }
  }

  @override
  void dispose() {
    _projectCtrl.dispose();
    _poCtrl.dispose();
    _notesCtrl.dispose();
    _termsCtrl.dispose();
    _extraDiscCtrl.dispose();
    _fxCtrl.dispose();
    _initialPayCtrl.dispose();
    super.dispose();
  }

  Invoice _buildPreviewInvoice(AppStore store) {
    return Invoice(
      id: widget.existing?.id ?? 'preview',
      number: _docNumber,
      docType: _docType,
      issueDate: _issueDate,
      dueDate: _dueDate,
      partyId: _party?.id ?? '',
      partyName: _party?.name ?? 'Client',
      partyGstin: _party?.gstin ?? '',
      placeOfSupply: _placeOfSupply,
      projectName: _projectCtrl.text.trim(),
      poNumber: _poCtrl.text.trim(),
      currency: _currency,
      exchangeRate: _fxRate,
      isExportLut: _isExportLut,
      items: _items,
      extraDiscount: _extraDiscount,
      tdsSection: _tdsSection,
      roundOffEnabled: _roundOff,
      notes: _notesCtrl.text.trim(),
      terms: _termsCtrl.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;
    final preview = _buildPreviewInvoice(store);
    final interState = preview.isInterState(store.profile.state);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? s.createBill : s.editBill),
        actions: [
          TextButton.icon(
            onPressed: () => _save(store),
            icon: const Icon(Icons.check_rounded, size: 19),
            label: Text(
              s.save,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.netReceivable,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      Fmt.currency(
                        preview.netPayable,
                        preview.currencySymbol,
                        decimals: _currency != 'INR',
                      ),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _save(store),
                icon: const Icon(Icons.save_rounded, size: 18),
                label: Text(s.save),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Document Type & Number
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<DocType>(
                          initialValue: _docType,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: s.t('Document Type', 'दस्तावेज़ प्रकार'),
                            isDense: true,
                          ),
                          items: DocType.values
                              .map((d) => DropdownMenuItem(
                                    value: d,
                                    child: Text(d.label(s.isHi)),
                                  ))
                              .toList(),
                          onChanged: widget.existing != null
                              ? null
                              : (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _docType = v;
                                    _docNumber = store.nextDocNumber(v);
                                  });
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          initialValue: _docNumber,
                          decoration: InputDecoration(
                            labelText: s.t('Invoice No.', 'बिल नंबर'),
                            isDense: true,
                          ),
                          onChanged: (v) => _docNumber = v.trim(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _dateTile(
                          s.t('Issue Date', 'जारी दिनांक'),
                          _issueDate,
                          (d) => setState(() => _issueDate = d),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _dateTile(
                          s.t('Due Date', 'अंतिम दिनांक'),
                          _dueDate,
                          (d) => setState(() => _dueDate = d),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Party & Place of Supply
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
                          _docType.isPurchaseLike
                              ? s.t('Vendor / Supplier', 'वेंडर / सप्लायर')
                              : s.t('Bill To (Client)', 'क्लाइंट चुनें'),
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final added = await showPartyEditorSheet(
                            context,
                            store,
                            defaultType: _docType.isPurchaseLike
                                ? PartyType.vendor
                                : PartyType.customer,
                          );
                          if (added != null) {
                            setState(() {
                              _party = added;
                              _placeOfSupply = added.state;
                              _isExportLut = added.state.contains('Export');
                            });
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(s.addParty),
                      ),
                    ],
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _party?.id,
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: s.t('Select party', 'पार्टी चुनें'),
                      isDense: true,
                    ),
                    items: store.parties
                        .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                '${p.name} (${p.type == PartyType.customer ? 'Client' : 'Vendor'})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (id) {
                      if (id == null) return;
                      final p = store.partyById(id);
                      if (p == null) return;
                      setState(() {
                        _party = p;
                        _placeOfSupply = p.state;
                        _isExportLut = p.state.contains('Export');
                        if (_isExportLut) {
                          _currency = 'USD';
                          _fxRate = 84.5;
                          _fxCtrl.text = '84.5';
                        } else {
                          _currency = 'INR';
                          _fxRate = 1.0;
                          _fxCtrl.text = '1.0';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: indianStates.contains(_placeOfSupply)
                        ? _placeOfSupply
                        : store.profile.state,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: s.t('Place of Supply', 'सप्लाई का राज्य'),
                      isDense: true,
                    ),
                    items: indianStates
                        .map((st) => DropdownMenuItem(
                              value: st,
                              child: Text(st),
                            ))
                        .toList(),
                    onChanged: (st) {
                      if (st == null) return;
                      setState(() {
                        _placeOfSupply = st;
                        _isExportLut = st.contains('Export');
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _projectCtrl,
                          decoration: InputDecoration(
                            labelText: s.t('Project / Sprint', 'प्रोजेक्ट का नाम'),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _poCtrl,
                          decoration: InputDecoration(
                            labelText: s.t('PO / Ref No.', 'PO / रेफरेंस नं.'),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _currency,
                          decoration: InputDecoration(
                            labelText: s.t('Currency', 'मुद्रा'),
                            isDense: true,
                          ),
                          items: currencySymbols.keys
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text('$c (${currencySymbols[c]})'),
                                  ))
                              .toList(),
                          onChanged: (c) {
                            if (c == null) return;
                            setState(() {
                              _currency = c;
                              _fxRate = c == 'INR'
                                  ? 1.0
                                  : (c == 'USD'
                                      ? 84.5
                                      : (c == 'EUR' ? 91.0 : 106.0));
                              _fxCtrl.text = _fxRate.toString();
                            });
                          },
                        ),
                      ),
                      if (_currency != 'INR') ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _fxCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: '1 $_currency = ₹',
                              isDense: true,
                            ),
                            onChanged: (v) => setState(
                                () => _fxRate = double.tryParse(v) ?? 1.0),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_docType.supportsGst)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(
                        s.t('Export under LUT (0% IGST)',
                            'LUT एक्सपोर्ट (0% IGST)'),
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      value: _isExportLut,
                      onChanged: (v) => setState(() => _isExportLut = v),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Line Items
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
                          s.t('Services / Line Items (${_items.length})',
                              'सेवाएँ / आइटम (${_items.length})'),
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _pickCatalogItem(context, store),
                        icon: const Icon(Icons.layers_outlined, size: 16),
                        label: Text(s.t('Catalog', 'कैटलॉग')),
                      ),
                      TextButton.icon(
                        onPressed: () => _editLineItem(context, null, null),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(s.t('Custom', 'नया')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (_items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          s.t('Tap Catalog or Custom to add services/items',
                              'सेवा या आइटम जोड़ने के लिए Catalog या Custom दबाएँ'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    )
                  else
                    ..._items.asMap().entries.map((entry) {
                      final i = entry.key;
                      final it = entry.value;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _editLineItem(context, it, i),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      it.name,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'SAC/HSN: ${it.hsnSac} • ${it.qty} ${it.unit} × ${Fmt.currency(it.rate, preview.currencySymbol)} • GST ${_isExportLut ? 0 : it.gstRate.toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  Fmt.currency(
                                    _isExportLut ? it.taxableValue : it.lineTotal,
                                    preview.currencySymbol,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                InkWell(
                                  onTap: () =>
                                      setState(() => _items.removeAt(i)),
                                  child: const Padding(
                                    padding: EdgeInsets.only(top: 4),
                                    child: Icon(Icons.delete_outline_rounded,
                                        size: 16, color: AppColors.danger),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Tax, TDS, Discount Summary
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _extraDiscCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                '${s.t('Extra Discount', 'अतिरिक्त छूट')} (${preview.currencySymbol})',
                            isDense: true,
                          ),
                          onChanged: (v) => setState(
                              () => _extraDiscount = double.tryParse(v) ?? 0),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<TdsSection>(
                          initialValue: _tdsSection,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: s.t('TDS Section', 'TDS सेक्शन'),
                            isDense: true,
                          ),
                          items: TdsSection.values
                              .map((t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(t.label(),
                                        overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (t) {
                            if (t == null) return;
                            setState(() => _tdsSection = t);
                          },
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(s.roundOff),
                    value: _roundOff,
                    onChanged: (v) => setState(() => _roundOff = v),
                  ),
                  const Divider(),
                  const SizedBox(height: 6),
                  _sumRow(s.subtotal,
                      Fmt.currency(preview.taxableValue, preview.currencySymbol)),
                  if (preview.taxTotal > 0 && interState)
                    _sumRow('IGST',
                        Fmt.currency(preview.taxTotal, preview.currencySymbol)),
                  if (preview.taxTotal > 0 && !interState) ...[
                    _sumRow(
                        'CGST',
                        Fmt.currency(
                            preview.taxTotal / 2, preview.currencySymbol)),
                    _sumRow(
                        'SGST',
                        Fmt.currency(
                            preview.taxTotal / 2, preview.currencySymbol)),
                  ],
                  if (preview.tdsAmount > 0)
                    _sumRow(
                      '${s.tdsDeducted} (${_tdsSection.rate}%)',
                      '- ${Fmt.currency(preview.tdsAmount, preview.currencySymbol)}',
                      color: AppColors.info,
                    ),
                  const Divider(height: 16),
                  _sumRow(
                    s.netReceivable,
                    Fmt.currency(preview.netPayable, preview.currencySymbol,
                        decimals: _currency != 'INR'),
                    bold: true,
                    color: AppColors.primaryDark,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Optional Inline Payment & Notes
          if (widget.existing == null &&
              (_docType.affectsReceivables || _docType.affectsPayables)) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('Payment Received Now (Optional)',
                          'अभी प्राप्त पेमेंट (वैकल्पिक)'),
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _initialPayCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: s.t('Amount (₹)', 'राशि (₹)'),
                              hintText: '0',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<PaymentMode>(
                            initialValue: _initialMode,
                            decoration: InputDecoration(
                              labelText: s.t('Mode', 'माध्यम'),
                              isDense: true,
                            ),
                            items: PaymentMode.values
                                .map((m) => DropdownMenuItem(
                                      value: m,
                                      child: Text(m.label(s.isHi)),
                                    ))
                                .toList(),
                            onChanged: (m) {
                              if (m != null) setState(() => _initialMode = m);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: s.t('Notes', 'नोट्स / संदेश'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _termsCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: s.t('Terms & Conditions', 'नियम और शर्तें'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _dateTile(
      String label, DateTime dt, ValueChanged<DateTime> onPicked) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: dt,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
        );
        if (picked != null) onPicked(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
        ),
        child: Text(
          Fmt.date(dt),
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _sumRow(String k, String v, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: TextStyle(
              fontSize: bold ? 14.5 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: color ?? AppColors.textSecondary,
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 15.5 : 13.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: color ?? AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  void _pickCatalogItem(BuildContext context, AppStore store) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        builder: (_, ctrl) => ListView.builder(
          controller: ctrl,
          padding: const EdgeInsets.all(14),
          itemCount: store.items.length,
          itemBuilder: (_, idx) {
            final it = store.items[idx];
            return ListTile(
              title: Text(it.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                'SAC/HSN ${it.hsnSac} • GST ${it.gstRate.toStringAsFixed(0)}% • ${it.category.label(store.s.isHi)}',
              ),
              trailing: Text(
                Fmt.inr(it.salePrice),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              onTap: () {
                setState(() {
                  _items.add(
                    InvoiceItem(
                      itemId: it.id,
                      name: it.name,
                      description: it.description,
                      hsnSac: it.hsnSac,
                      qty: 1,
                      unit: it.unit,
                      rate: _docType.isPurchaseLike
                          ? it.purchasePrice
                          : it.salePrice,
                      gstRate: _isExportLut ? 0 : it.gstRate,
                      purchaseCost: it.purchasePrice,
                    ),
                  );
                });
                Navigator.pop(context);
              },
            );
          },
        ),
      ),
    );
  }

  void _editLineItem(
      BuildContext context, InvoiceItem? existing, int? index) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final sacCtrl = TextEditingController(text: existing?.hsnSac ?? '998314');
    final qtyCtrl =
        TextEditingController(text: (existing?.qty ?? 1).toString());
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'Project');
    final rateCtrl =
        TextEditingController(text: (existing?.rate ?? 0).toString());
    final discCtrl = TextEditingController(
        text: (existing?.discountPercent ?? 0).toString());
    double gst = existing?.gstRate ?? (_isExportLut ? 0 : 18);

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
                const Text('Service / Line Item',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Item / Service Name')),
                const SizedBox(height: 8),
                TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                          controller: sacCtrl,
                          decoration:
                              const InputDecoration(labelText: 'SAC / HSN')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                          controller: unitCtrl,
                          decoration: const InputDecoration(labelText: 'Unit')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Qty / Hrs'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Rate'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: discCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Disc %'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<double>(
                  initialValue: [0.0, 5.0, 12.0, 18.0, 28.0].contains(gst)
                      ? gst
                      : 18.0,
                  decoration: const InputDecoration(labelText: 'GST %'),
                  items: [0.0, 5.0, 12.0, 18.0, 28.0]
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text('${r.toStringAsFixed(0)}% GST'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => gst = v);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final line = InvoiceItem(
                        itemId: existing?.itemId,
                        name: nameCtrl.text.trim().isEmpty
                            ? 'IT Service'
                            : nameCtrl.text.trim(),
                        description: descCtrl.text.trim(),
                        hsnSac: sacCtrl.text.trim(),
                        qty: double.tryParse(qtyCtrl.text) ?? 1,
                        unit: unitCtrl.text.trim(),
                        rate: double.tryParse(rateCtrl.text) ?? 0,
                        discountPercent: double.tryParse(discCtrl.text) ?? 0,
                        gstRate: gst,
                        purchaseCost: existing?.purchaseCost ?? 0,
                      );
                      setState(() {
                        if (index != null) {
                          _items[index] = line;
                        } else {
                          _items.add(line);
                        }
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save Line Item'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _save(AppStore store) {
    final s = store.s;
    if (_party == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t('Please select a client or vendor',
              'कृपया क्लाइंट या वेंडर चुनें')),
        ),
      );
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t('Add at least one service or item',
              'कम से कम एक सेवा या आइटम जोड़ें')),
        ),
      );
      return;
    }

    final isNew = widget.existing == null;
    final inv = Invoice(
      id: widget.existing?.id ?? _uuid.v4(),
      number: _docNumber.isEmpty ? store.nextDocNumber(_docType) : _docNumber,
      docType: _docType,
      issueDate: _issueDate,
      dueDate: _dueDate,
      partyId: _party!.id,
      partyName: _party!.name,
      partyGstin: _party!.gstin,
      placeOfSupply: _placeOfSupply,
      projectName: _projectCtrl.text.trim(),
      poNumber: _poCtrl.text.trim(),
      currency: _currency,
      exchangeRate: _fxRate,
      isExportLut: _isExportLut,
      items: _items,
      extraDiscount: _extraDiscount,
      tdsSection: _tdsSection,
      roundOffEnabled: _roundOff,
      notes: _notesCtrl.text.trim(),
      terms: _termsCtrl.text.trim(),
      isCancelled: widget.existing?.isCancelled ?? false,
      referenceInvoiceId: widget.existing?.referenceInvoiceId,
    );

    final initPay = double.tryParse(_initialPayCtrl.text.trim());
    store.saveInvoice(
      inv,
      isNew: isNew,
      initialPayment: initPay,
      initialMode: _initialMode,
    );

    if (isNew) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: inv.id),
        ),
      );
    } else {
      Navigator.pop(context);
    }
  }
}
