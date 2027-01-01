import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AccentThemeOption {
  final String id;
  final String nameEn;
  final String nameHi;
  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primaryBorder;

  const AccentThemeOption({
    required this.id,
    required this.nameEn,
    required this.nameHi,
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primaryBorder,
  });
}

const List<AccentThemeOption> appAccentThemes = [
  AccentThemeOption(
    id: 'indigo',
    nameEn: 'Classic Blue',
    nameHi: 'क्लासिक नीला',
    primary: Color(0xFF1D4ED8),
    primaryDark: Color(0xFF1E3A8A),
    primaryLight: Color(0xFFEFF6FF),
    primaryBorder: Color(0xFFBFDBFE),
  ),
  AccentThemeOption(
    id: 'emerald',
    nameEn: 'Emerald Teal',
    nameHi: 'एमराल्ड टील',
    primary: Color(0xFF0F766E),
    primaryDark: Color(0xFF115E59),
    primaryLight: Color(0xFFF0FDFA),
    primaryBorder: Color(0xFF99F6E4),
  ),
  AccentThemeOption(
    id: 'violet',
    nameEn: 'Royal Violet',
    nameHi: 'रॉयल वॉयलेट',
    primary: Color(0xFF6D28D9),
    primaryDark: Color(0xFF4C1D95),
    primaryLight: Color(0xFFF5F3FF),
    primaryBorder: Color(0xFFDDD6FE),
  ),
  AccentThemeOption(
    id: 'slate',
    nameEn: 'Executive Slate',
    nameHi: 'स्लेट ग्रे',
    primary: Color(0xFF334155),
    primaryDark: Color(0xFF0F172A),
    primaryLight: Color(0xFFF1F5F9),
    primaryBorder: Color(0xFFCBD5E1),
  ),
  AccentThemeOption(
    id: 'amber',
    nameEn: 'Saffron Gold',
    nameHi: 'केसरिया गोल्ड',
    primary: Color(0xFFB45309),
    primaryDark: Color(0xFF78350F),
    primaryLight: Color(0xFFFFFBEB),
    primaryBorder: Color(0xFFFDE68A),
  ),
];

class AppColors {
  static const Color primary = Color(0xFF1D4ED8);
  static const Color primaryDark = Color(0xFF1E3A8A);
  static const Color primaryLight = Color(0xFFEFF6FF);
  static const Color primaryBorder = Color(0xFFBFDBFE);

  static const Color accent = Color(0xFF0F766E);
  static const Color accentLight = Color(0xFFF0FDFA);

  static const Color background = Color(0xFFF4F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8FAFC);

  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFEDF2F7);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color success = Color(0xFF059669);
  static const Color successLight = Color(0xFFECFDF5);
  static const Color successBorder = Color(0xFFA7F3D0);

  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerLight = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color info = Color(0xFF4F46E5);
  static const Color infoLight = Color(0xFFEEF2FF);
}

class AppTheme {
  static ThemeData light({bool isHindi = false, int accentIndex = 0}) {
    // 100% offline: never attempt runtime font downloads over HTTP
    GoogleFonts.config.allowRuntimeFetching = false;

    final safeIdx = accentIndex.clamp(0, appAccentThemes.length - 1);
    final accent = appAccentThemes[safeIdx];

    final colorScheme = ColorScheme.fromSeed(
      seedColor: accent.primary,
      primary: accent.primary,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      error: AppColors.danger,
      brightness: Brightness.light,
    );

    const fontFamily = 'PlusJakartaSans';
    const fontFallback = <String>[
      'NotoSansDevanagari',
      'Noto Sans Devanagari',
      'Roboto',
      'sans-serif',
    ];

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: isHindi ? 'NotoSansDevanagari' : fontFamily,
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          fontFamily: isHindi ? 'NotoSansDevanagari' : fontFamily,
          fontFamilyFallback: fontFallback,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accent.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent.primary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: accent.primaryLight,
        checkmarkColor: accent.primary,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: accent.primaryLight,
        elevation: 2,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: accent.primary,
              fontFamilyFallback: fontFallback,
            );
          }
          return const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
            fontFamilyFallback: fontFallback,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: accent.primary, size: 23);
          }
          return const IconThemeData(color: AppColors.textSecondary, size: 22);
        }),
      ),
    );
  }
}
