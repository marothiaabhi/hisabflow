import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'invoice_detail_screen.dart';
import 'invoice_editor_screen.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  String _query = '';
  DocType? _selectedType;
  InvoiceStatus? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;
    final isHi = s.isHi;

    final filtered = store.invoices.where((inv) {
      if (_selectedType != null && inv.docType != _selectedType) return false;
      final st = store.statusOfInvoice(inv);
      if (_selectedStatus != null && st != _selectedStatus) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return inv.number.toLowerCase().contains(q) ||
            inv.partyName.toLowerCase().contains(q) ||
            inv.projectName.toLowerCase().contains(q) ||
            inv.items.any((it) => it.hsnSac.toLowerCase().contains(q));
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.billsTitle),
        actions: [
          LanguageTogglePill(store: store),
          const SizedBox(width: 12),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_invoices',
        onPressed: () => _openCreatePicker(context, s),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.createBill),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: s.t(
                      'Search invoice, client, project, SAC...',
                      'बिल, क्लाइंट, प्रोजेक्ट या SAC खोजें...',
                    ),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () => setState(() => _query = ''),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _miniStat(s.statusPaid, Fmt.compact(store.totalCollectedAmount),
                        AppColors.success, AppColors.successLight),
                    const SizedBox(width: 6),
                    _miniStat(s.t('Pending', 'बकाया'), Fmt.compact(store.totalReceivables),
                        AppColors.primary, AppColors.primaryLight),
                    const SizedBox(width: 6),
                    _miniStat(s.statusOverdue, Fmt.compact(store.totalOverdueAmount),
                        AppColors.danger, AppColors.dangerLight),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _filterChip(
                        label: s.all,
                        selected: _selectedType == null,
                        onTap: () => setState(() => _selectedType = null),
                      ),
                      ...DocType.values.map(
                        (type) => _filterChip(
                          label: type.label(isHi),
                          selected: _selectedType == type,
                          onTap: () => setState(() => _selectedType = type),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _statusChip(s.all, null),
                      _statusChip(s.statusPaid, InvoiceStatus.paid),
                      _statusChip(s.statusPartial, InvoiceStatus.partial),
                      _statusChip(s.statusUnpaid, InvoiceStatus.unpaid),
                      _statusChip(s.statusOverdue, InvoiceStatus.overdue),
                      _statusChip(s.statusDraft, InvoiceStatus.draft),
                      _statusChip(s.statusCancelled, InvoiceStatus.cancelled),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: s.t('No bills found', 'कोई बिल नहीं मिला'),
                    subtitle: s.t(
                      'Try changing filters or create a new GST invoice.',
                      'फ़िल्टर बदलें या नया GST बिल बनाएँ।',
                    ),
                    actionLabel: s.createBill,
                    onAction: () => _openCreatePicker(context, s),
                  )
                : ListView.builder(
                    // Preserves scroll position when returning from payment/detail screen!
                    key: const PageStorageKey('invoices_list_scroll'),
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
                    itemCount: filtered.length,
                    itemBuilder: (_, idx) {
                      final inv = filtered[idx];
                      final st = store.statusOfInvoice(inv);
                      final bal = store.balanceForInvoice(inv);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  InvoiceDetailScreen(invoiceId: inv.id),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          InfoPill(
                                            text: inv.docType.label(isHi),
                                            color: inv.docType.isPurchaseLike
                                                ? AppColors.danger
                                                : AppColors.primary,
                                            bgColor: inv.docType.isPurchaseLike
                                                ? AppColors.dangerLight
                                                : AppColors.primaryLight,
                                          ),
                                          if (inv.isExportLut)
                                            const InfoPill(
                                              text: 'LUT EXPORT',
                                              color: AppColors.accent,
                                              bgColor: AppColors.accentLight,
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    StatusBadge(status: st, s: s),
                                  ],
                                ),
                                const SizedBox(height: 9),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            inv.partyName,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            inv.projectName.isEmpty
                                                ? inv.number
                                                : '${inv.number} • ${inv.projectName}',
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
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          Fmt.currency(inv.grandTotal,
                                              inv.currencySymbol),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            fontFeatures: [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                        if (inv.currency != 'INR')
                                          Text(
                                            '≈ ${Fmt.inr(inv.grandTotalInr)}',
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const Divider(height: 1),
                                const SizedBox(height: 7),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          Fmt.date(inv.issueDate),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        if (inv.tdsAmount > 0) ...[
                                          const SizedBox(width: 8),
                                          Text(
                                            'TDS ${inv.tdsSection.rate.toStringAsFixed(0)}%',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.info,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    if ((inv.docType.affectsReceivables ||
                                            inv.docType.affectsPayables) &&
                                        !inv.isCancelled &&
                                        bal > 1)
                                      Text(
                                        '${s.balanceDue}: ${Fmt.inr(bal)}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.danger,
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

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _statusChip(String label, InvoiceStatus? status) {
    final selected = _selectedStatus == status;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _selectedStatus = status),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? AppColors.textPrimary : AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  void _openCreatePicker(BuildContext context, dynamic s) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('Choose Document Type', 'बिल / दस्तावेज़ का प्रकार चुनें'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DocType.values.map((t) {
                  return ActionChip(
                    avatar: Icon(
                      t.isPurchaseLike
                          ? Icons.shopping_bag_outlined
                          : Icons.description_outlined,
                      size: 16,
                      color: t.isPurchaseLike
                          ? AppColors.danger
                          : AppColors.primary,
                    ),
                    label: Text(t.label(s.isHi)),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => InvoiceEditorScreen(initialType: t),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniStat(String label, String val, Color fg, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg),
            ),
            Text(
              val,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: fg,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
