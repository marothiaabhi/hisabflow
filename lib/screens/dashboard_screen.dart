import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'expenses_screen.dart';
import 'invoice_detail_screen.dart';
import 'invoice_editor_screen.dart';
import 'parties_screen.dart';
import 'recurring_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;
  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;
    final dueRetainers = store.retainers.where((r) => r.isDueNow).toList();
    final alerts = store.items
        .where((i) => i.isLowStock || i.isExpiringSoon)
        .toList();
    final recentInvoices = store.invoices.take(5).toList();
    final trend = store.monthlyTrend;
    final wide = MediaQuery.sizeOf(context).width >= 860;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.receipt_long_rounded,
                  color: Colors.white, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          s.appName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.successBorder),
                        ),
                        child: Text(
                          'FY ${store.profile.financialYear}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    store.profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          LanguageTogglePill(store: store),
          const SizedBox(width: 6),
          IconButton(
            tooltip: s.settingsTitle,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined, size: 22),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {},
        child: ListView(
          key: const PageStorageKey('dashboard_scroll'),
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 24 : 14,
            vertical: 14,
          ),
          children: [
            // Hero Cashflow Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined,
                          color: Colors.white70, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          s.t('Total Cash & Bank Balance', 'कुल कैश और बैंक बैलेंस'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.offline_pin_rounded,
                                size: 12, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              s.offlineBadge,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Fmt.inr(store.totalCashAndBank),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _heroStat(
                          s.t('GST Payable (Est.)', 'अनुमानित GST देय'),
                          Fmt.inr((store.outputGst - store.inputGst)
                              .clamp(0.0, double.infinity)),
                        ),
                      ),
                      Container(
                          width: 1, height: 28, color: Colors.white24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _heroStat(
                          s.t('TDS Receivable', 'TDS रिसीवेबल'),
                          Fmt.inr(store.totalTdsReceivable),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 4 KPI Cards
            GridView.count(
              crossAxisCount: wide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: wide ? 1.45 : 1.28,
              children: [
                KpiCard(
                  label: s.toCollect,
                  value: Fmt.compact(store.totalReceivables),
                  subtitle: '${store.parties.where((p) => p.type == PartyType.customer).length} ${s.customers}',
                  icon: Icons.south_west_rounded,
                  color: AppColors.success,
                  bgColor: AppColors.successLight,
                  onTap: () => onNavigateTab(2),
                ),
                KpiCard(
                  label: s.toPay,
                  value: Fmt.compact(store.totalPayables),
                  subtitle: '${store.parties.where((p) => p.type == PartyType.vendor).length} ${s.vendors}',
                  icon: Icons.north_east_rounded,
                  color: AppColors.danger,
                  bgColor: AppColors.dangerLight,
                  onTap: () => onNavigateTab(2),
                ),
                KpiCard(
                  label: s.monthRevenue,
                  value: Fmt.compact(store.thisMonthRevenue),
                  subtitle: s.t('Incl. GST & Export', 'GST व एक्सपोर्ट सहित'),
                  icon: Icons.trending_up_rounded,
                  color: AppColors.primary,
                  bgColor: AppColors.primaryLight,
                  onTap: () => onNavigateTab(1),
                ),
                KpiCard(
                  label: s.netProfit,
                  value: Fmt.compact(store.netProfit),
                  subtitle: s.t('After Expenses', 'खर्च घटाने के बाद'),
                  icon: Icons.pie_chart_outline_rounded,
                  color: AppColors.accent,
                  bgColor: AppColors.accentLight,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportsScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quick Actions
            SectionHeader(title: s.quickActions),
            const SizedBox(height: 6),
            SizedBox(
              height: 88,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _QuickActionTile(
                    icon: Icons.add_circle_outline_rounded,
                    label: s.newInvoice,
                    color: AppColors.primary,
                    bg: AppColors.primaryLight,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InvoiceEditorScreen(
                            initialType: DocType.taxInvoice),
                      ),
                    ),
                  ),
                  _QuickActionTile(
                    icon: Icons.description_outlined,
                    label: s.newQuote,
                    color: AppColors.info,
                    bg: AppColors.infoLight,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InvoiceEditorScreen(
                            initialType: DocType.quotation),
                      ),
                    ),
                  ),
                  _QuickActionTile(
                    icon: Icons.payments_outlined,
                    label: s.addExpense,
                    color: AppColors.danger,
                    bg: AppColors.dangerLight,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                    ),
                  ),
                  _QuickActionTile(
                    icon: Icons.person_add_alt_1_outlined,
                    label: s.addParty,
                    color: AppColors.success,
                    bg: AppColors.successLight,
                    onTap: () => showPartyEditorSheet(context, store),
                  ),
                  _QuickActionTile(
                    icon: Icons.autorenew_rounded,
                    label: s.newRetainer,
                    color: AppColors.warning,
                    bg: AppColors.warningLight,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const RecurringScreen()),
                    ),
                  ),
                  _QuickActionTile(
                    icon: Icons.bar_chart_rounded,
                    label: s.t('GST Reports', 'GST रिपोर्ट्स'),
                    color: AppColors.accent,
                    bg: AppColors.accentLight,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ReportsScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Recurring Retainers Due Banner
            if (dueRetainers.isNotEmpty) ...[
              SectionHeader(
                title: '${s.retainersDue} (${dueRetainers.length})',
                actionText: s.viewAll,
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RecurringScreen()),
                ),
              ),
              const SizedBox(height: 6),
              ...dueRetainers.take(2).map(
                    (c) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: AppColors.warningBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.autorenew_rounded,
                              color: AppColors.warning, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.title,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${c.partyName} • ${Fmt.inr(c.amount)} + GST • ${Fmt.shortDate(c.nextDueDate)}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.warning,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              minimumSize: Size.zero,
                              textStyle: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            onPressed: () {
                              final inv =
                                  store.generateInvoiceFromRetainer(c);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      InvoiceDetailScreen(invoiceId: inv.id),
                                ),
                              );
                            },
                            child: Text(s.generateNow),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 10),
            ],

            // Revenue vs Expense Chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.revenueVsExpense,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _legendDot(AppColors.primary, s.t('Rev', 'आय')),
                        const SizedBox(width: 10),
                        _legendDot(const Color(0xFFF59E0B), s.t('Exp', 'खर्च')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!store.hasAnyChartData)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.insert_chart_outlined_rounded,
                                size: 32, color: AppColors.textMuted),
                            const SizedBox(height: 6),
                            Text(
                              s.t('No transactions yet — chart updates live',
                                  'अभी कोई एंट्री नहीं — बिल बनते ही चार्ट दिखेगा'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      SizedBox(
                        height: 185,
                        child: BarChart(
                          BarChartData(
                            maxY: (() {
                              double peak = 0;
                              for (final m in trend) {
                                final r = m['revenue'] as double;
                                final e = m['expense'] as double;
                                if (r > peak) peak = r;
                                if (e > peak) peak = e;
                              }
                              return peak <= 0 ? 10000.0 : (peak * 1.25).ceilToDouble();
                            })(),
                            alignment: BarChartAlignment.spaceAround,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) => const FlLine(
                                color: AppColors.divider,
                                strokeWidth: 1,
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 44,
                                  getTitlesWidget: (v, meta) {
                                    if (v == meta.max) {
                                      return const SizedBox.shrink();
                                    }
                                    return Text(
                                      v == 0 ? '0' : '${(v / 1000).round()}K',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textMuted,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, _) {
                                    final i = v.toInt();
                                    if (i < 0 || i >= trend.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        trend[i]['label'] as String,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            barGroups: List.generate(trend.length, (i) {
                              final rev = (trend[i]['revenue'] as double);
                              final exp = (trend[i]['expense'] as double);
                              return BarChartGroupData(
                                x: i,
                                barsSpace: 4,
                                barRods: [
                                  BarChartRodData(
                                    toY: rev,
                                    color: AppColors.primary,
                                    width: 11,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  BarChartRodData(
                                    toY: exp,
                                    color: const Color(0xFFF59E0B),
                                    width: 11,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Alerts (Low stock / Expiring licenses/SSL)
            if (alerts.isNotEmpty) ...[
              SectionHeader(
                title: s.alertsTitle,
                actionText: s.viewAll,
                onAction: () => onNavigateTab(3),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: alerts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final item = alerts[idx];
                    final isExp = item.isExpiringSoon;
                    return Container(
                      width: 230,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isExp
                              ? AppColors.dangerBorder
                              : AppColors.warningBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isExp
                                ? Icons.schedule_rounded
                                : Icons.inventory_2_outlined,
                            color: isExp ? AppColors.danger : AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  isExp
                                      ? '${s.expiringSoon}: ${Fmt.shortDate(item.expiryDate!)}'
                                      : '${s.lowStock}: ${item.stockQty.toStringAsFixed(0)} ${item.unit}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isExp
                                        ? AppColors.danger
                                        : AppColors.warning,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Recent Invoices
            SectionHeader(
              title: s.recentBills,
              actionText: s.viewAll,
              onAction: () => onNavigateTab(1),
            ),
            const SizedBox(height: 6),
            if (recentInvoices.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.receipt_long_outlined,
                          size: 32, color: AppColors.primary),
                      const SizedBox(height: 8),
                      Text(
                        s.t('Clean slate — ready for billing!',
                            'बिल्कुल नया खाता — बिल बनाने के लिए तैयार!'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.t(
                          'Add your first client or create a GST invoice — all saved offline.',
                          'अपना पहला क्लाइंट जोड़ें या नया GST बिल बनाएँ — सब ऑफ़लाइन सेव होगा।',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const InvoiceEditorScreen(
                                initialType: DocType.taxInvoice),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(s.t('Create First Invoice', 'पहला बिल बनाएँ')),
                      ),
                    ],
                  ),
                ),
              )
            else
            ...recentInvoices.map((inv) {
              final status = store.statusOfInvoice(inv);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceDetailScreen(invoiceId: inv.id),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          inv.partyName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Fmt.currency(inv.grandTotal, inv.currencySymbol),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Row(
                      children: [
                        Text(
                          '${inv.number} • ${Fmt.shortDate(inv.issueDate)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        StatusBadge(status: status, s: s),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      margin: const EdgeInsets.only(right: 9),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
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
