import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  ItemCategory? _cat;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    final list = store.items.where((it) {
      if (_cat != null && it.category != _cat) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return it.name.toLowerCase().contains(q) ||
            it.hsnSac.toLowerCase().contains(q) ||
            it.serialOrKey.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.itemsTitle),
        actions: [
          LanguageTogglePill(store: store),
          const SizedBox(width: 12),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_items',
        onPressed: () => _openItemSheet(context, store),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.addItem),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: s.t('Search service, SAC/HSN, serial...',
                        'सेवा, SAC/HSN या सीरियल खोजें...'),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(s.all),
                          selected: _cat == null,
                          onSelected: (_) => setState(() => _cat = null),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      ...ItemCategory.values.map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(c.label(s.isHi)),
                            selected: _cat == c,
                            onSelected: (_) => setState(() => _cat = c),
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
              key: const PageStorageKey('items_list_scroll'),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
              itemCount: list.length,
              itemBuilder: (_, idx) {
                final it = list[idx];
                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: it.isExpiringSoon
                          ? AppColors.dangerBorder
                          : (it.isLowStock
                              ? AppColors.warningBorder
                              : AppColors.border),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      InfoPill(
                                        text: it.category.label(s.isHi),
                                        color: AppColors.primary,
                                        bgColor: AppColors.primaryLight,
                                      ),
                                      InfoPill(
                                        text: 'SAC/HSN ${it.hsnSac}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    it.name,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (it.description.isNotEmpty)
                                    Text(
                                      it.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  Fmt.inr(it.salePrice),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                                Text(
                                  '/${it.unit} • ${it.gstRate.toStringAsFixed(0)}% GST',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (it.trackStock)
                              InfoPill(
                                text:
                                    'Stock: ${it.stockQty.toStringAsFixed(0)} ${it.unit}',
                                color: it.isLowStock
                                    ? AppColors.warning
                                    : AppColors.success,
                                bgColor: it.isLowStock
                                    ? AppColors.warningLight
                                    : AppColors.successLight,
                              ),
                            if (it.serialOrKey.isNotEmpty)
                              InfoPill(
                                text: it.serialOrKey,
                                icon: Icons.qr_code_2_rounded,
                              ),
                            if (it.expiryDate != null)
                              InfoPill(
                                text: 'Exp: ${Fmt.shortDate(it.expiryDate!)}',
                                color: it.isExpiringSoon
                                    ? AppColors.danger
                                    : AppColors.textSecondary,
                                bgColor: it.isExpiringSoon
                                    ? AppColors.dangerLight
                                    : AppColors.surfaceMuted,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Divider(height: 1),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (it.trackStock)
                              TextButton.icon(
                                onPressed: () =>
                                    _adjustStockDialog(context, store, it),
                                icon: const Icon(Icons.tune_rounded, size: 16),
                                label: Text(s.t('Stock +/-', 'स्टॉक बदलें')),
                              ),
                            TextButton.icon(
                              onPressed: () => _showQrTag(context, it),
                              icon: const Icon(Icons.qr_code_rounded, size: 16),
                              label: Text(s.t('QR Tag', 'QR टैग')),
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  _openItemSheet(context, store, existing: it),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: Text(s.edit),
                            ),
                          ],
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

  void _showQrTag(BuildContext context, CatalogItem it) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(it.name, style: const TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(
              data:
                  'HISABFLOW|${it.hsnSac}|${it.name}|${it.serialOrKey}|INR:${it.salePrice}',
              size: 160,
            ),
            const SizedBox(height: 8),
            Text('SAC/HSN: ${it.hsnSac} • ${Fmt.inr(it.salePrice)}'),
            if (it.serialOrKey.isNotEmpty)
              Text(it.serialOrKey,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _adjustStockDialog(
      BuildContext context, AppStore store, CatalogItem it) {
    final qtyCtrl = TextEditingController(text: '1');
    final reasonCtrl = TextEditingController(text: 'Manual adjustment');
    bool add = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Stock: ${it.name}', style: const TextStyle(fontSize: 15)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('+ Add')),
                  ButtonSegment(value: false, label: Text('- Reduce')),
                ],
                selected: {add},
                onSelectionChanged: (v) => setDlg(() => add = v.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Qty (${it.unit})'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(store.s.cancel),
            ),
            FilledButton(
              onPressed: () {
                final q = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (q > 0) {
                  store.adjustStock(
                    it.id,
                    add ? q : -q,
                    reasonCtrl.text.trim(),
                  );
                }
                Navigator.pop(ctx);
              },
              child: Text(store.s.save),
            ),
          ],
        ),
      ),
    );
  }

  void _openItemSheet(BuildContext context, AppStore store,
      {CatalogItem? existing}) {
    final s = store.s;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final sacCtrl = TextEditingController(text: existing?.hsnSac ?? '998314');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'Project');
    final saleCtrl = TextEditingController(
        text: (existing?.salePrice ?? 0).toStringAsFixed(0));
    final costCtrl = TextEditingController(
        text: (existing?.purchasePrice ?? 0).toStringAsFixed(0));
    final stockCtrl = TextEditingController(
        text: (existing?.stockQty ?? 0).toStringAsFixed(0));
    final serialCtrl = TextEditingController(text: existing?.serialOrKey ?? '');
    final godownCtrl =
        TextEditingController(text: existing?.godown ?? 'Main Office');
    ItemCategory cat = existing?.category ?? ItemCategory.itService;
    double gst = existing?.gstRate ?? 18;
    bool track = existing?.trackStock ?? false;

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
                Text(
                  existing == null ? s.addItem : s.edit,
                  style: const TextStyle(
                      fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ItemCategory>(
                  initialValue: cat,
                  decoration: InputDecoration(labelText: s.t('Category', 'कैटेगरी')),
                  items: ItemCategory.values
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c.label(s.isHi)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => cat = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                      labelText: s.t('Service / Asset Name', 'सेवा / आइटम नाम')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  decoration: InputDecoration(
                      labelText: s.t('Description', 'विवरण')),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: sacCtrl,
                        decoration:
                            const InputDecoration(labelText: 'SAC / HSN'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: InputDecoration(
                            labelText: s.t('Unit', 'इकाई (Hrs/Project)')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: saleCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: s.t('Sale Rate (₹)', 'बिक्री दर (₹)')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: s.t('Cost Rate (₹)', 'खरीद लागत (₹)')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: gst,
                        decoration: const InputDecoration(labelText: 'GST %'),
                        items: [0.0, 5.0, 12.0, 18.0, 28.0]
                            .map((r) => DropdownMenuItem(
                                  value: r,
                                  child: Text('${r.toStringAsFixed(0)}%'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheet(() => gst = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: serialCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Serial / License Key'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.t('Track Stock Qty & Godown',
                      'स्टॉक और गोडाउन ट्रैक करें')),
                  value: track,
                  onChanged: (v) => setSheet(() => track = v),
                ),
                if (track)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Stock Qty'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: godownCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Location / Godown'),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty) return;
                      store.saveItem(
                        CatalogItem(
                          id: existing?.id ?? const Uuid().v4(),
                          name: nameCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          category: cat,
                          hsnSac: sacCtrl.text.trim(),
                          unit: unitCtrl.text.trim(),
                          salePrice: double.tryParse(saleCtrl.text.trim()) ?? 0,
                          purchasePrice:
                              double.tryParse(costCtrl.text.trim()) ?? 0,
                          gstRate: gst,
                          trackStock: track,
                          stockQty: double.tryParse(stockCtrl.text.trim()) ?? 0,
                          serialOrKey: serialCtrl.text.trim(),
                          godown: godownCtrl.text.trim(),
                          expiryDate: existing?.expiryDate,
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
