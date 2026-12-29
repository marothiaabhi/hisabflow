import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_strings.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';

class Fmt {
  static final _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  static final _inrDec = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String inr(num value, {bool decimals = false}) {
    return decimals ? _inrDec.format(value) : _inr.format(value);
  }

  static String currency(num value, String symbol, {bool decimals = false}) {
    if (symbol == '₹') return inr(value, decimals: decimals);
    final nf = NumberFormat.currency(
      locale: 'en_US',
      symbol: symbol,
      decimalDigits: decimals ? 2 : 0,
    );
    return nf.format(value);
  }

  static String compact(num value) {
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 10000000) return '$sign₹${(abs / 10000000).toStringAsFixed(2)}Cr';
    if (abs >= 100000) return '$sign₹${(abs / 100000).toStringAsFixed(1)}L';
    if (abs >= 1000) return '$sign₹${(abs / 1000).toStringAsFixed(1)}K';
    return '$sign₹${abs.toStringAsFixed(0)}';
  }

  static String date(DateTime dt) => DateFormat('dd MMM yyyy').format(dt);
  static String shortDate(DateTime dt) => DateFormat('dd MMM').format(dt);
  static String dateTime(DateTime dt) =>
      DateFormat('dd MMM, hh:mm a').format(dt);

  static String upiUri({
    required String upiId,
    required String name,
    required double amount,
    required String note,
  }) {
    final encodedName = Uri.encodeComponent(name);
    final encodedNote = Uri.encodeComponent(note);
    final amt = amount > 0 ? '&am=${amount.toStringAsFixed(2)}' : '';
    return 'upi://pay?pa=$upiId&pn=$encodedName$amt&cu=INR&tn=$encodedNote';
  }
}

class LanguageTogglePill extends StatelessWidget {
  final AppStore store;
  const LanguageTogglePill({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final isHi = store.lang == AppLang.hi;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: store.toggleLanguage,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primaryBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.translate_rounded,
                size: 14, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              isHi ? 'EN' : 'हिं',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final InvoiceStatus status;
  final AppStrings s;
  const StatusBadge({super.key, required this.status, required this.s});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;
    String text;

    switch (status) {
      case InvoiceStatus.paid:
        bg = AppColors.successLight;
        fg = AppColors.success;
        border = AppColors.successBorder;
        text = s.statusPaid;
        break;
      case InvoiceStatus.partial:
        bg = AppColors.warningLight;
        fg = AppColors.warning;
        border = AppColors.warningBorder;
        text = s.statusPartial;
        break;
      case InvoiceStatus.overdue:
        bg = AppColors.dangerLight;
        fg = AppColors.danger;
        border = AppColors.dangerBorder;
        text = s.statusOverdue;
        break;
      case InvoiceStatus.unpaid:
        bg = AppColors.primaryLight;
        fg = AppColors.primary;
        border = AppColors.primaryBorder;
        text = s.statusUnpaid;
        break;
      case InvoiceStatus.cancelled:
        bg = AppColors.surfaceMuted;
        fg = AppColors.textMuted;
        border = AppColors.border;
        text = s.statusCancelled;
        break;
      case InvoiceStatus.draft:
        bg = AppColors.infoLight;
        fg = AppColors.info;
        border = const Color(0xFFC7D2FE);
        text = s.statusDraft;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback? onTap;

  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 17, color: color),
                  ),
                  const Spacer(),
                  if (onTap != null)
                    const Icon(Icons.chevron_right_rounded,
                        size: 18, color: AppColors.textMuted),
                ],
              ),
              const SizedBox(height: 11),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (actionText != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionText!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class InfoPill extends StatelessWidget {
  final String text;
  final Color color;
  final Color bgColor;
  final IconData? icon;

  const InfoPill({
    super.key,
    required this.text,
    this.color = AppColors.textSecondary,
    this.bgColor = AppColors.surfaceMuted,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
