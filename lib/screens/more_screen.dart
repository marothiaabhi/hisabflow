import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'backup_screen.dart';
import 'cash_bank_screen.dart';
import 'expenses_screen.dart';
import 'privacy_screen.dart';
import 'recurring_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'tools_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.moreTitle),
        actions: [
          LanguageTogglePill(store: store),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Firm Snapshot Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.business_rounded,
                      color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.profile.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'GSTIN: ${store.profile.gstin}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'UPI: ${store.profile.upiId}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          SectionHeader(title: s.t('Accounting Modules', 'अकाउंटिंग मॉड्यूल')),
          const SizedBox(height: 6),
          _menuCard(
            context,
            icon: Icons.payments_outlined,
            color: AppColors.danger,
            bg: AppColors.dangerLight,
            title: s.expensesTitle,
            subtitle: s.t(
              'Cloud, Payroll, SaaS, Rent, ITC tracking',
              'क्लाउड, सैलरी, SaaS, किराया और ITC ट्रैकिंग',
            ),
            trailingText: Fmt.compact(store.totalExpensesAmount),
            page: const ExpensesScreen(),
          ),
          _menuCard(
            context,
            icon: Icons.account_balance_outlined,
            color: AppColors.primary,
            bg: AppColors.primaryLight,
            title: s.cashBankTitle,
            subtitle: s.t(
              'Multi-bank accounts, transfers & CSV reconciliation',
              'बैंक खाते, ट्रांसफ़र और CSV रिकॉन्सिलिएशन',
            ),
            trailingText: Fmt.compact(store.totalCashAndBank),
            page: const CashBankScreen(),
          ),
          _menuCard(
            context,
            icon: Icons.autorenew_rounded,
            color: AppColors.warning,
            bg: AppColors.warningLight,
            title: s.recurringTitle,
            subtitle: s.t(
              'Monthly/Quarterly IT retainers & 1-tap billing',
              'मासिक/तिमाही AMC और 1-क्लिक बिलिंग',
            ),
            trailingText:
                '${store.retainers.where((r) => r.active).length} Active',
            page: const RecurringScreen(),
          ),
          _menuCard(
            context,
            icon: Icons.assessment_outlined,
            color: AppColors.accent,
            bg: AppColors.accentLight,
            title: s.reportsTitle,
            subtitle: s.t(
              'P&L, GSTR-1/2/3B, HSN/SAC, TDS, Ageing, JSON/CSV',
              'P&L, GSTR-1/2/3B, HSN/SAC, TDS, एजिंग और JSON/CSV',
            ),
            trailingText: '10+',
            page: const ReportsScreen(),
          ),
          const SizedBox(height: 14),
          SectionHeader(title: s.t('Tools, Backup & Security', 'टूल्स, बैकअप और सुरक्षा')),
          const SizedBox(height: 6),
          _menuCard(
            context,
            icon: Icons.backup_rounded,
            color: AppColors.success,
            bg: AppColors.successLight,
            title: s.t('Backup & Auto-Backup (12 AM)', 'बैकअप और ऑटो-बैकअप (12 AM)'),
            subtitle: s.t(
              'Manual file backup, daily midnight auto-save & restore',
              'फ़ाइल बैकअप, रोज़ रात 12 बजे ऑटो-सेव और रीस्टोर',
            ),
            trailingText: store.autoBackupEnabled ? 'ON' : 'OFF',
            page: const BackupScreen(),
          ),
          _menuCard(
            context,
            icon: Icons.calculate_outlined,
            color: AppColors.info,
            bg: AppColors.infoLight,
            title: s.t('Business Calculators', 'बिज़नेस कैलकुलेटर'),
            subtitle: s.t(
              'Offline GST, Profit Margin & Business Loan EMI',
              'ऑफ़लाइन GST, प्रॉफ़िट मार्जिन और लोन EMI',
            ),
            trailingText: '3',
            page: const ToolsScreen(),
          ),
          _menuCard(
            context,
            icon: Icons.verified_user_outlined,
            color: AppColors.accent,
            bg: AppColors.accentLight,
            title: s.t('Privacy & Play Protect', 'प्राइवेसी और सुरक्षा'),
            subtitle: s.t(
              'Zero tracking, offline policy & Data Safety info',
              'ज़ीरो ट्रैकिंग, ऑफ़लाइन पॉलिसी और डेटा सुरक्षा',
            ),
            page: const PrivacyScreen(),
          ),
          _menuCard(
            context,
            icon: Icons.settings_outlined,
            color: AppColors.textPrimary,
            bg: AppColors.surfaceMuted,
            title: s.settingsTitle,
            subtitle: s.t(
              'GSTIN, Themes, UPI QR, Bank details, PIN lock',
              'GSTIN, थीम, UPI QR, बैंक और पिन लॉक',
            ),
            page: const SettingsScreen(),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.successBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded,
                    color: AppColors.success, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('All Features Unlocked — Zero Paywall',
                            'सभी फ़ीचर्स अनलॉक — कोई पेवॉल नहीं'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.success,
                        ),
                      ),
                      Text(
                        s.t(
                          '100% offline-ready local database with instant JSON backup & CA-ready GST reports.',
                          '100% ऑफ़लाइन डेटाबेस, JSON बैकअप और CA-रेडी GST रिपोर्ट्स।',
                        ),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _menuCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
    String? trailingText,
    required Widget page,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page),
        ),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailingText != null)
              Text(
                trailingText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
