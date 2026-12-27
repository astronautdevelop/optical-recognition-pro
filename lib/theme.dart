// lib/theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color sepiaDark = Color(0xFF4A3728);
  static const Color sepiaLight = Color(0xFFC4A484);
  static const Color sepiaAccent = Color(0xFF8B6F47);

  static const Color bgLight = Color(0xFFF7F3EC);
  static const Color surfaceLight = Color(0xFFFDFBF7);
  static const Color surfaceAltLight = Color(0xFFEFE8DC);
  static const Color inkLight = Color(0xFF2B211A);
  static const Color inkSoftLight = Color(0xFF6B5A4A);
  static const Color accentLight = Color(0xFFB8865B);

  static const Color bgDark = Color(0xFF1A1612);
  static const Color surfaceDark = Color(0xFF241E18);
  static const Color surfaceAltDark = Color(0xFF2E2620);
  static const Color inkDark = Color(0xFFEDE4D6);
  static const Color inkSoftDark = Color(0xFFA99B8A);
  static const Color accentDark = Color(0xFFC99A6B);
}

const Color kSepiaDark = AppColors.sepiaDark;
const Color kSepiaLight = AppColors.sepiaLight;
const Color kSepiaAccent = AppColors.sepiaAccent;

TextTheme _buildTextTheme(Color ink, Color inkSoft) {
  final base = GoogleFonts.interTextTheme();
  return base.copyWith(
    bodyLarge: base.bodyLarge?.copyWith(color: ink, fontSize: 14),
    bodyMedium: base.bodyMedium?.copyWith(color: ink, fontSize: 13),
    bodySmall: base.bodySmall?.copyWith(color: inkSoft, fontSize: 12),
    titleSmall: base.titleSmall?.copyWith(
      color: ink,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
    ),
    titleMedium: base.titleMedium?.copyWith(
      color: ink,
      fontWeight: FontWeight.w600,
    ),
    headlineSmall: base.headlineSmall?.copyWith(
      color: ink,
      fontWeight: FontWeight.w700,
    ),
    labelLarge: base.labelLarge?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
    ),
  );
}

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accentLight,
    brightness: Brightness.light,
    surface: AppColors.surfaceLight,
  ).copyWith(
    primary: AppColors.accentLight,
    onPrimary: Colors.white,
    surface: AppColors.surfaceLight,
    onSurface: AppColors.inkLight,
    surfaceContainerHighest: AppColors.surfaceAltLight,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bgLight,
    textTheme: _buildTextTheme(AppColors.inkLight, AppColors.inkSoftLight),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.black.withOpacity(0.06)),
      ),
    ),
    dividerColor: const Color(0xFFE2DACC),
    dividerTheme: const DividerThemeData(
      color: Color(0xFFE2DACC),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: AppColors.bgLight,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      hintStyle: TextStyle(color: AppColors.inkSoftLight, fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.accentLight, width: 1.5),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor:
          WidgetStateProperty.all(AppColors.accentLight.withOpacity(0.45)),
      thickness: WidgetStateProperty.all(8),
    ),
  );
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accentDark,
    brightness: Brightness.dark,
    surface: AppColors.surfaceDark,
  ).copyWith(
    primary: AppColors.accentDark,
    onPrimary: AppColors.bgDark,
    surface: AppColors.surfaceDark,
    onSurface: AppColors.inkDark,
    surfaceContainerHighest: AppColors.surfaceAltDark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bgDark,
    textTheme: _buildTextTheme(AppColors.inkDark, AppColors.inkSoftDark),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.white.withOpacity(0.06)),
      ),
    ),
    dividerColor: const Color(0xFF3D3631),
    dividerTheme: const DividerThemeData(
      color: Color(0xFF3D3631),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: AppColors.bgDark,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      hintStyle: TextStyle(color: AppColors.inkSoftDark, fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.accentDark, width: 1.5),
      ),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor:
          WidgetStateProperty.all(AppColors.accentDark.withOpacity(0.45)),
      thickness: WidgetStateProperty.all(8),
    ),
  );
}

/// Font editoriali per il documento generato (con fallback di sistema).
TextStyle documentBodyStyle({
  required String preferredFamily,
  required double fontSize,
  FontWeight weight = FontWeight.normal,
  Color? color,
}) {
  if (preferredFamily == 'Lora') {
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: weight,
      height: 1.65,
      color: color,
    );
  }
  if (preferredFamily == 'Source Serif 4') {
    return GoogleFonts.sourceSerif4(
      fontSize: fontSize,
      fontWeight: weight,
      height: 1.65,
      color: color,
    );
  }
  return TextStyle(
    fontFamily: preferredFamily,
    fontFamilyFallback: const [
      'Microsoft YaHei', 'Malgun Gothic', 'Yu Gothic', 'Segoe UI',
    ],
    fontSize: fontSize,
    fontWeight: weight,
    height: 1.65,
    color: color,
  );
}