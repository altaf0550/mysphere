import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mysphere/core/constants/app_constants.dart';

TextTheme buildTextTheme(String fontFamily, Brightness brightness) {
  final baseColor = brightness == Brightness.light
      ? const Color(0xFF0F172A)
      : const Color(0xFFF8FAFC);

  TextStyle style({
    required double size,
    FontWeight weight = FontWeight.w400,
    double? height,
    double? letterSpacing,
    Color? color,
  }) {
    return _font(fontFamily)(
      fontSize: size,
      fontWeight: weight,
      height: height != null ? height / size : null,
      letterSpacing: letterSpacing,
      color: color ?? baseColor,
    );
  }

  return TextTheme(
    displayLarge: style(
      size: 40,
      weight: FontWeight.w700,
      height: 48,
      letterSpacing: -0.8,
    ),
    displayMedium: style(
      size: 32,
      weight: FontWeight.w600,
      height: 40,
      letterSpacing: -0.32,
    ),
    displaySmall: style(size: 24, weight: FontWeight.w600, height: 32),
    headlineLarge: style(size: 24, weight: FontWeight.w600, height: 32),
    headlineMedium: style(size: 20, weight: FontWeight.w600, height: 28),
    headlineSmall: style(size: 18, weight: FontWeight.w600, height: 24),
    titleLarge: style(size: 18, weight: FontWeight.w600, height: 24),
    titleMedium: style(size: 16, weight: FontWeight.w600, height: 22),
    titleSmall: style(size: 14, weight: FontWeight.w600, height: 20),
    bodyLarge: style(size: 16, height: 24),
    bodyMedium: style(size: 14, height: 20),
    bodySmall: style(size: 12, height: 16),
    labelLarge: style(size: 14, weight: FontWeight.w600, height: 20),
    labelMedium: style(
      size: 12,
      weight: FontWeight.w700,
      height: 16,
      letterSpacing: 0.6,
    ),
    labelSmall: style(
      size: 11,
      weight: FontWeight.w600,
      height: 14,
      letterSpacing: 0.5,
    ),
  );
}

TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  double? height,
  double? letterSpacing,
  Color? color,
})
_font(String family) {
  switch (family) {
    case 'Inter':
      return GoogleFonts.inter;
    case 'Outfit':
      return GoogleFonts.outfit;
    case 'Roboto':
      return GoogleFonts.roboto;
    case 'Noto Sans':
      return GoogleFonts.notoSans;
    case 'Plus Jakarta Sans':
    default:
      return GoogleFonts.plusJakartaSans;
  }
}

TextStyle numericStyle(TextTheme theme, {Color? color}) {
  return theme.headlineLarge!.copyWith(
    fontWeight: FontWeight.w500,
    letterSpacing: -0.24,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

String fontFamilyKey(AppFontFamily font) => font.label;
