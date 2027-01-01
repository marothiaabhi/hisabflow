import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.reportsTitle),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.download_rounded),
              tooltip: 'Export CA Pack',
              onSelected: (v) => _export(context, store, v),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'gstr1_json',
                  child: Text(s.t('Export GSTR-1 JSON', 'GSTR-1 JSON एक्सपोर्ट')),
                ),
                PopupMenuItem(
                  value: 'csv',
                  child: Text(
                      s.t('Export Invoices CSV', 'इनवॉइस CSV एक्सपोर्ट')),
                ),
                PopupMenuItem(
                  value: 'backup',
                  child: Text(
                      s.t('Export Full JSON Backup', 'पूरा JSON बैकअप')),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: [
              Tab(text: s.t('P&L & Balance', 'लाभ-हानि')),
              Tab(text: s.t('Daybook', 'डे-बुक')),
              Tab(text: s.t('GSTR-1 / 3B', 'GST रिपोर्ट')),
              Tab(text: 'HSN / SAC'),
              Tab(text: 'TDS'),
              Tab(text: s.t('Ageing', 'बकाया एजिंग')),
              Tab(text: s.t('Audit Trail', 'ऑडिट लॉग')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _pnlAndBalanceTab(store),
            _daybookTab(store),
            _gstTab(context, store),
            _hsnTab(store),
            _tdsTab(store),
            _ageingTab(store),
            _auditTab(store),
          ],
        ),
      ),
    );
  }

  Widget _pnlAndBalanceTab(AppStore store) {
    final s = store.s;
    final rev = store.totalRevenueTaxable;
    final exp = store.totalExpensesAmount;
    final pur = store.totalPurchaseTaxable;
    final profit = store.netProfit;
    final margin = rev > 0 ? (profit / rev * 100) : 0.0;
    final gstNet = (store.outputGst - store.inputGst).clamp(0.0, double.infinity);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('Profit & Loss Summary', 'लाभ और हानि (P&L)'),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
                const Divider(height: 18),
                _line(s.t('Net Sales Revenue (Excl. GST)', 'शुद्ध बिक्री आय'),
                    Fmt.inr(rev),
                    color: AppColors.success),
                _line(s.t('Purchase Bills (Hardware/Cost)', 'खरीद बिल'),
                    '- ${Fmt.inr(pur)}',
                    color: AppColors.danger),
                _line(s.t('Operating Expenses', 'परिचालन खर्च'),
                    '- ${Fmt.inr(exp)}',
                    color: AppColors.danger),
                const Divider(height: 18),
                _line(
                  s.t('Net Profit (${margin.toStringAsFixed(1)}% margin)',
                      'शुद्ध लाभ (${margin.toStringAsFixed(1)}%)'),
                  Fmt.inr(profit),
                  bold: true,
                  color: profit >= 0 ? AppColors.success : AppColors.danger,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('Balance Sheet Snapshot', 'बैलेंस शीट सारांश'),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
                const Divider(height: 18),
                Text(s.t('ASSETS', 'संपत्ति (Assets)'),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted)),
                const SizedBox(height: 4),
                _line(s.t('Cash & Bank Balances', 'कैश और बैंक'),
                    Fmt.inr(store.totalCashAndBank)),
                _line(s.t('Accounts Receivable', 'क्लाइंट से लेना है'),
                    Fmt.inr(store.totalReceivables)),
                _line(s.t('TDS Receivable', 'TDS रिसीवेबल'),
                    Fmt.inr(store.totalTdsReceivable)),
                _line(s.t('Tracked Stock / Hardware Value', 'स्टॉक/हार्डवेयर मूल्य'),
                    Fmt.inr(store.inventoryAssetValue)),
                const SizedBox(height: 10),
                Text(s.t('LIABILITIES', 'देनदारियाँ (Liabilities)'),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted)),
                const SizedBox(height: 4),
                _line(s.t('Accounts Payable (Vendors)', 'वेंडर को देना है'),
                    Fmt.inr(store.totalPayables),
                    color: AppColors.danger),
                _line(s.t('Net GST Payable (Est.)', 'अनुमानित GST देय'),
                    Fmt.inr(gstNet),
                    color: AppColors.warning),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('Bill-Wise Profit', 'बिल-वार लाभ'),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
                const Divider(height: 16),
                ...store.invoices
                    .where((i) => !i.isCancelled && i.docType == DocType.taxInvoice)
                    .map((inv) => _line(
                          '${inv.number} • ${inv.partyName}',
                          Fmt.inr(inv.estimatedProfitInr),
                          color: inv.estimatedProfitInr >= 0
                              ? AppColors.success
                              : AppColors.danger,
                        )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _gstTab(BuildContext context, AppStore store) {
    final s = store.s;
    final outGst = store.outputGst;
    final inGst = store.inputGst;
    final netGst = outGst - inGst;

    final b2b = store.invoices.where((i) =>
        !i.isCancelled &&
        i.docType == DocType.taxInvoice &&
        !i.isExportLut &&
        i.partyGstin.isNotEmpty);
    final exp = store.invoices.where((i) =>
        !i.isCancelled &&
        i.docType == DocType.taxInvoice &&
        i.isExportLut);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('GSTR-3B Summary',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _export(context, store, 'gstr1_json'),
                      icon: const Icon(Icons.code_rounded, size: 16),
                      label: const Text('JSON'),
                    ),
                  ],
                ),
                const Divider(height: 16),
                _line(s.t('Output GST (Sales)', 'आउटपुट GST (बिक्री)'),
                    Fmt.inr(outGst, decimals: true)),
                _line(s.t('Input Tax Credit (Purchases + Exp)', 'इनपुट ITC'),
                    '- ${Fmt.inr(inGst, decimals: true)}',
                    color: AppColors.success),
                const Divider(height: 16),
                _line(
                  netGst >= 0
                      ? s.t('Net GST Payable', 'देय GST')
                      : s.t('Net ITC Carry Forward', 'बचा हुआ ITC'),
                  Fmt.inr(netGst.abs(), decimals: true),
                  bold: true,
                  color: netGst >= 0 ? AppColors.danger : AppColors.success,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('GSTR-1 — B2B Supplies (${b2b.length})',
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w800)),
                const Divider(height: 16),
                ...b2b.map((inv) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${inv.number} • ${inv.partyName}',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                Text('GSTIN: ${inv.partyGstin} • ${inv.placeOfSupply}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(Fmt.inr(inv.taxableValue * inv.exchangeRate),
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700)),
                              Text('Tax: ${Fmt.inr(inv.taxTotal * inv.exchangeRate)}',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.primary)),
                            ],
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
        if (exp.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('GSTR-1 — Export under LUT (${exp.length})',
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800)),
                  const Divider(height: 16),
                  ...exp.map((inv) => _line(
                        '${inv.number} • ${inv.partyName} (${inv.currency})',
                        Fmt.inr(inv.taxableValue * inv.exchangeRate),
                        color: AppColors.accent,
                      )),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _hsnTab(AppStore store) {
    final summary = store.hsnSacSummary;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('HSN / SAC Wise Outward Summary',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const Divider(height: 16),
                ...summary.entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          InfoPill(
                            text: e.key,
                            color: AppColors.primary,
                            bgColor: AppColors.primaryLight,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Qty: ${e.value['qty']!.toStringAsFixed(0)} • Taxable: ${Fmt.inr(e.value['taxable']!)}',
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary),
                            ),
                          ),
                          Text(
                            Fmt.inr(e.value['tax']!),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tdsTab(AppStore store) {
    final tdsInvs = store.invoices
        .where((i) => !i.isCancelled && i.tdsAmount > 0)
        .toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('TDS Receivable (Form 26AS Match)',
                          style: TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                    ),
                    Text(
                      Fmt.inr(store.totalTdsReceivable),
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.info),
                    ),
                  ],
                ),
                const Divider(height: 16),
                if (tdsInvs.isEmpty)
                  const Text('No TDS entries recorded yet.')
                else
                  ...tdsInvs.map((inv) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${inv.number} • ${inv.partyName}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                  Text(inv.tdsSection.label(),
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            Text(
                              Fmt.inr(inv.tdsAmount * inv.exchangeRate),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.info),
                            ),
                          ],
                        ),
                      )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _ageingTab(AppStore store) {
    final buckets = store.receivableAgeingBuckets;
    final total = buckets.values.fold(0.0, (a, b) => a + b);
    final colors = [
      AppColors.success,
      AppColors.primary,
      AppColors.warning,
      AppColors.danger,
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Receivable Ageing Analysis',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Total Unpaid: ${Fmt.inr(total)}',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary)),
                const Divider(height: 18),
                ...buckets.entries.toList().asMap().entries.map((entry) {
                  final i = entry.key;
                  final label = entry.value.key;
                  final val = entry.value.value;
                  final ratio = total > 0 ? (val / total) : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(label,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13)),
                            Text(Fmt.inr(val),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: colors[i])),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(6),
                          color: colors[i],
                          backgroundColor: AppColors.surfaceMuted,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _daybookTab(AppStore store) {
    final s = store.s;
    final rows = store.daybookEntries;
    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.menu_book_outlined,
        title: s.t('Daybook is empty', 'डे-बुक अभी खाली है'),
        subtitle: s.t(
          'All sales, purchases, payments, and expenses appear here chronologically.',
          'सभी बिक्री, खरीद, पेमेंट और खर्च तारीख़ के क्रम में यहाँ दिखेंगे।',
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: rows.length,
      itemBuilder: (_, idx) {
        final r = rows[idx];
        final isIn = r['isIn'] as bool;
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            dense: true,
            leading: Icon(
              isIn ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: isIn ? AppColors.success : AppColors.danger,
              size: 20,
            ),
            title: Text(
              r['title'] as String,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${r['subtitle']} • ${Fmt.date(r['date'] as DateTime)}',
              style: const TextStyle(fontSize: 11.5),
            ),
            trailing: Text(
              '${isIn ? '+' : '-'} ${Fmt.inr(r['amount'] as double)}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isIn ? AppColors.success : AppColors.danger,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _auditTab(AppStore store) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: store.auditLogs.length,
      itemBuilder: (_, idx) {
        final a = store.auditLogs[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.history_rounded,
                color: AppColors.primary, size: 20),
            title: Text(a.detail,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: Text('${a.action} • ${Fmt.dateTime(a.timestamp)}',
                style: const TextStyle(fontSize: 11)),
          ),
        );
      },
    );
  }

  Widget _line(String k, String v, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              k,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: bold ? 14 : 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 15 : 13.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color ?? AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _export(
      BuildContext context, AppStore store, String kind) async {
    String data;
    if (kind == 'gstr1_json') {
      data = store.exportGstr1Json();
    } else if (kind == 'csv') {
      data = store.exportInvoicesCsv();
    } else {
      data = store.exportBackupJson();
    }
    try {
      await SharePlus.instance.share(ShareParams(text: data));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: data));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(store.s.copied)));
      }
    }
  }
}
