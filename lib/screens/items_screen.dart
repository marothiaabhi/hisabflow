import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:uuid/uuid.dart';
import '../data/global_tech_catalog.dart';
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
  String? _globalGroup;
  String _query = '';
  String _globalQuery = '';

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    final myList = store.items.where((it) {
      if (_cat != null && it.category != _cat) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return it.name.toLowerCase().contains(q) ||
            it.hsnSac.toLowerCase().contains(q) ||
            it.serialOrKey.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final globalList = GlobalTechCatalog.all.where((g) {
      if (_globalGroup != null && g.group != _globalGroup) return false;
      if (_globalQuery.isNotEmpty) {
        final q = _globalQuery.toLowerCase();
        return g.name.toLowerCase().contains(q) ||
            g.group.toLowerCase().contains(q) ||
            g.hsnSac.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.itemsTitle),
          actions: [
            LanguageTogglePill(store: store),
            const SizedBox(width: 12),
          ],
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: [
              Tab(
                text: s.t(
                  'My Catalog (${store.items.length})',
                  'मेरा कैटलॉग (${store.items.length})',
                ),
              ),
              Tab(
                text: s.t(
                  'Global Tech (${GlobalTechCatalog.all.length})',
                  'ग्लोबल टेक (${GlobalTechCatalog.all.length})',
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'fab_items',
          onPressed: () => _openItemSheet(context, store),
          icon: const Icon(Icons.add_rounded),
          label: Text(s.addItem),
        ),
        body: TabBarView(
          children: [
            // TAB 1: My Active Catalog (with custom prices, stock, serials, edit/delete)
            Column(
              children: [
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  child: Column(
                    children: [
                      TextField(
                        decoration: InputDecoration(
                          hintText: s.t('Search your items, SAC/HSN, serial...',
                              'अपना आइटम, SAC/HSN या सीरियल खोजें...'),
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
                  child: myList.isEmpty
                      ? EmptyState(
                          icon: Icons.layers_outlined,
                          title: s.t('Your catalog is empty',
                              'आपका कैटलॉग अभी खाली है'),
                          subtitle: s.t(
                            'Add custom items OR open "Global Tech" tab to pick from ${GlobalTechCatalog.all.length}+ IT, Camera, Networking & SaaS products (text-only) and set your own price.',
                            'नया आइटम जोड़ें या "ग्लोबल टेक" टैब से ${GlobalTechCatalog.all.length}+ IT, कैमरा, नेटवर्किंग व SaaS प्रोडक्ट चुनकर अपना रेट सेट करें।',
                          ),
                          actionLabel: s.addItem,
                          onAction: () => _openItemSheet(context, store),
                        )
                      : ListView.builder(
                          key: const PageStorageKey('items_list_scroll'),
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 100),
                          itemCount: myList.length,
                          itemBuilder: (_, idx) {
                            final it = myList[idx];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 9),
                              child: Padding(
                                padding: const EdgeInsets.all(13),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 4,
                                                children: [
                                                  InfoPill(
                                                    text: it.category
                                                        .label(s.isHi),
                                                    color: AppColors.primary,
                                                    bgColor:
                                                        AppColors.primaryLight,
                                                  ),
                                                  InfoPill(
                                                    text:
                                                        'SAC/HSN ${it.hsnSac}',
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
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.textSecondary,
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
                                              Fmt.inr(it.salePrice),
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures()
                                                ],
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
                                            text:
                                                'Exp: ${Fmt.shortDate(it.expiryDate!)}',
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
                                    Wrap(
                                      alignment: WrapAlignment.end,
                                      children: [
                                        if (it.trackStock)
                                          TextButton.icon(
                                            onPressed: () =>
                                                _adjustStockDialog(
                                                    context, store, it),
                                            icon: const Icon(
                                                Icons.tune_rounded,
                                                size: 16),
                                            label: Text(
                                                s.t('Stock', 'स्टॉक')),
                                          ),
                                        TextButton.icon(
                                          onPressed: () =>
                                              _showQrTag(context, it),
                                          icon: const Icon(
                                              Icons.qr_code_rounded,
                                              size: 16),
                                          label: const Text('QR'),
                                        ),
                                        TextButton.icon(
                                          onPressed: () => _openItemSheet(
                                              context, store,
                                              existing: it),
                                          icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 16),
                                          label: Text(s.edit),
                                        ),
                                        IconButton(
                                          tooltip: s.delete,
                                          onPressed: () => _confirmDelete(
                                              context, store, it),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: AppColors.danger,
                                          ),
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

            // TAB 2: Global Text-Only IT & Tech Catalog (NO photos, NO medicine, NO clothes!)
            Column(
              children: [
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        decoration: InputDecoration(
                          hintText: s.t(
                            'Search laptops, CCTV, routers, SaaS, HSN...',
                            'लैपटॉप, CCTV, राउटर, SaaS, HSN खोजें...',
                          ),
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: _globalQuery.isNotEmpty
                              ? IconButton(
                                  onPressed: () =>
                                      setState(() => _globalQuery = ''),
                                  icon:
                                      const Icon(Icons.close_rounded, size: 18),
                                )
                              : null,
                          isDense: true,
                        ),
                        onChanged: (v) =>
                            setState(() => _globalQuery = v.trim()),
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
                                label: Text(
                                    '${s.all} (${GlobalTechCatalog.all.length})'),
                                selected: _globalGroup == null,
                                onSelected: (_) =>
                                    setState(() => _globalGroup = null),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            ...GlobalTechCatalog.groups.map(
                              (grp) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(grp),
                                  selected: _globalGroup == grp,
                                  onSelected: (_) =>
                                      setState(() => _globalGroup = grp),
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
                    key: const PageStorageKey('global_catalog_scroll'),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 100),
                    itemCount: globalList.length,
                    itemBuilder: (_, idx) {
                      final g = globalList[idx];
                      final alreadyAdded = store.items.any((it) =>
                          it.name.toLowerCase() == g.name.toLowerCase());
                      return Card(
                        margin: const EdgeInsets.only(bottom: 7),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 3),
                          title: Text(
                            g.name,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                InfoPill(
                                  text: g.group,
                                  color: AppColors.primary,
                                  bgColor: AppColors.primaryLight,
                                ),
                                InfoPill(text: 'HSN/SAC ${g.hsnSac}'),
                                InfoPill(text: '${g.unit} • ${g.defaultGst.toStringAsFixed(0)}% GST'),
                              ],
                            ),
                          ),
                          trailing: alreadyAdded
                              ? const Icon(Icons.check_circle_rounded,
                                  color: AppColors.success, size: 22)
                              : FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    minimumSize: Size.zero,
                                    textStyle: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  onPressed: () =>
                                      _setPriceAndAddSheet(context, store, g),
                                  child: Text(s.t('+ Price', '+ रेट')),
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _setPriceAndAddSheet(
      BuildContext context, AppStore store, GlobalCatalogEntry g) {
    final s = store.s;
    final saleCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: g.trackStock ? '1' : '0');
    final serialCtrl = TextEditingController();
    double gst = g.defaultGst;
    bool track = g.trackStock;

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
                  g.name,
                  style: const TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  '${g.group} • HSN/SAC ${g.hsnSac} • Unit: ${g.unit}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: saleCtrl,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: s.t('Your Sale Price (₹) *',
                              'आपका बिक्री रेट (₹) *'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText:
                              s.t('Purchase Cost (₹)', 'खरीद लागत (₹)'),
                        ),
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
                            labelText: 'Serial / IMEI / Key'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.t('Track Stock Qty', 'स्टॉक मात्रा ट्रैक करें')),
                  value: track,
                  onChanged: (v) => setSheet(() => track = v),
                ),
                if (track)
                  TextField(
                    controller: stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: '${s.t('Opening Stock', 'ओपनिंग स्टॉक')} (${g.unit})',
                    ),
                  ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      final sale = double.tryParse(saleCtrl.text.trim()) ?? 0;
                      store.addFromGlobalCatalog(
                        g,
                        salePrice: sale,
                        purchasePrice:
                            double.tryParse(costCtrl.text.trim()) ?? 0,
                        gstRate: gst,
                        trackStock: track,
                        stockQty: double.tryParse(stockCtrl.text.trim()) ?? 0,
                        serialOrKey: serialCtrl.text.trim(),
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            s.t('Added "${g.name}" to My Catalog!',
                                '"${g.name}" आपके कैटलॉग में जुड़ गया!'),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                        s.t('Add to My Catalog', 'मेरे कैटलॉग में जोड़ें')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, AppStore store, CatalogItem it) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(store.s.t('Delete Item?', 'आइटम हटाएँ?')),
        content: Text(it.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(store.s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              store.deleteItem(it.id);
              Navigator.pop(ctx);
            },
            child: Text(store.s.delete),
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
          title:
              Text('Stock: ${it.name}', style: const TextStyle(fontSize: 15)),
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
                      it.id, add ? q : -q, reasonCtrl.text.trim());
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
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'Nos');
    final saleCtrl = TextEditingController(
        text: (existing?.salePrice ?? 0).toStringAsFixed(0));
    final costCtrl = TextEditingController(
        text: (existing?.purchasePrice ?? 0).toStringAsFixed(0));
    final stockCtrl = TextEditingController(
        text: (existing?.stockQty ?? 0).toStringAsFixed(0));
    final serialCtrl = TextEditingController(text: existing?.serialOrKey ?? '');
    final godownCtrl =
        TextEditingController(text: existing?.godown ?? 'Main Office');
    ItemCategory cat = existing?.category ?? ItemCategory.hardwareAsset;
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
                  decoration:
                      InputDecoration(labelText: s.t('Category', 'कैटेगरी')),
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
                  decoration:
                      InputDecoration(labelText: s.t('Description', 'विवरण')),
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
                            labelText: s.t('Unit', 'इकाई (Nos/Hrs)')),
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
                          decoration: const InputDecoration(
                              labelText: 'Location / Godown'),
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
