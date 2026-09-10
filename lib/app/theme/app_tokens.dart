import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_colors.dart';

/// The app's semantic colours, carried on `ThemeData` so they resolve through
/// `Theme.of(context)` and interpolate correctly during a theme cross-fade.
///
/// Screens should not read this directly — the `AppThemeX` getters in
/// `app_theme_extension.dart` are the public surface.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.brightness,
    required this.inflow,
    required this.outflow,
    required this.surface,
    required this.surfaceElevated,
    required this.background,
    required this.fieldFill,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.controlBorder,
    required this.emi,
    required this.cardPurchase,
    required this.warning,
    required this.portfolio,
    required this.accentTint,
    required this.brandGradient,
    required this.cardShadow,
    required this.softShadow,
  });

  final Brightness brightness;
  final Color inflow;
  final Color outflow;
  final Color surface;
  final Color surfaceElevated;
  final Color background;
  final Color fieldFill;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color controlBorder;
  final Color emi;
  final Color cardPurchase;
  final Color warning;
  final Color portfolio;
  final Color accentTint;
  final LinearGradient brandGradient;
  final BoxShadow cardShadow;
  final BoxShadow softShadow;

  bool get isDark => brightness == Brightness.dark;

  static const AppTokens light = AppTokens(
    brightness: Brightness.light,
    inflow: AppColors.lightInflow,
    outflow: AppColors.lightOutflow,
    surface: AppColors.lightSurface,
    surfaceElevated: AppColors.lightSurfaceElevated,
    background: AppColors.lightBackground,
    fieldFill: AppColors.lightFieldFill,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    border: AppColors.lightBorder,
    controlBorder: AppColors.lightControlBorder,
    emi: AppColors.lightEmi,
    cardPurchase: AppColors.lightCardPurchase,
    warning: AppColors.lightWarning,
    portfolio: AppColors.lightPortfolio,
    accentTint: AppColors.lightAccentTint,
    brandGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.lightInflow, AppColors.lightPortfolio],
    ),
    cardShadow: BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
    softShadow: BoxShadow(
      color: Color(0x14020617),
      blurRadius: 14,
      offset: Offset(0, 8),
    ),
  );

  static const AppTokens dark = AppTokens(
    brightness: Brightness.dark,
    inflow: AppColors.darkInflow,
    outflow: AppColors.darkOutflow,
    surface: AppColors.darkSurface,
    surfaceElevated: AppColors.darkSurfaceElevated,
    background: AppColors.darkBackground,
    fieldFill: AppColors.darkFieldFill,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    border: AppColors.darkBorder,
    controlBorder: AppColors.darkControlBorder,
    emi: AppColors.darkEmi,
    cardPurchase: AppColors.darkCardPurchase,
    warning: AppColors.darkWarning,
    portfolio: AppColors.darkPortfolio,
    accentTint: AppColors.darkAccentTint,
    brandGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.darkInflow, Color(0xFF8B5CF6)],
    ),
    cardShadow: BoxShadow(
      color: Color(0x330F172A),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
    softShadow: BoxShadow(
      color: Color(0x38020617),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  );

  static AppTokens of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  @override
  AppTokens copyWith({
    Brightness? brightness,
    Color? inflow,
    Color? outflow,
    Color? surface,
    Color? surfaceElevated,
    Color? background,
    Color? fieldFill,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? controlBorder,
    Color? emi,
    Color? cardPurchase,
    Color? warning,
    Color? portfolio,
    Color? accentTint,
    LinearGradient? brandGradient,
    BoxShadow? cardShadow,
    BoxShadow? softShadow,
  }) {
    return AppTokens(
      brightness: brightness ?? this.brightness,
      inflow: inflow ?? this.inflow,
      outflow: outflow ?? this.outflow,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      background: background ?? this.background,
      fieldFill: fieldFill ?? this.fieldFill,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      controlBorder: controlBorder ?? this.controlBorder,
      emi: emi ?? this.emi,
      cardPurchase: cardPurchase ?? this.cardPurchase,
      warning: warning ?? this.warning,
      portfolio: portfolio ?? this.portfolio,
      accentTint: accentTint ?? this.accentTint,
      brandGradient: brandGradient ?? this.brandGradient,
      cardShadow: cardShadow ?? this.cardShadow,
      softShadow: softShadow ?? this.softShadow,
    );
  }

  @override
  AppTokens lerp(covariant AppTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      brightness: t < 0.5 ? brightness : other.brightness,
      inflow: c(inflow, other.inflow),
      outflow: c(outflow, other.outflow),
      surface: c(surface, other.surface),
      surfaceElevated: c(surfaceElevated, other.surfaceElevated),
      background: c(background, other.background),
      fieldFill: c(fieldFill, other.fieldFill),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      border: c(border, other.border),
      controlBorder: c(controlBorder, other.controlBorder),
      emi: c(emi, other.emi),
      cardPurchase: c(cardPurchase, other.cardPurchase),
      warning: c(warning, other.warning),
      portfolio: c(portfolio, other.portfolio),
      accentTint: c(accentTint, other.accentTint),
      brandGradient: LinearGradient.lerp(
        brandGradient,
        other.brandGradient,
        t,
      )!,
      cardShadow: BoxShadow.lerp(cardShadow, other.cardShadow, t)!,
      softShadow: BoxShadow.lerp(softShadow, other.softShadow, t)!,
    );
  }
}
