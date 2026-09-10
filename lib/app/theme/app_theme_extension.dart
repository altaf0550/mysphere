import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_tokens.dart';

/// Semantic colour accessors used throughout the app.
///
/// These now resolve through `Theme.of(context).extension<AppTokens>()`, so a
/// theme switch animates the colours instead of snapping. If the extension is
/// somehow absent the brightness-matched defaults are used, which keeps
/// widgets rendered outside a full `MaterialApp` (tests, previews) working.
extension AppThemeX on BuildContext {
  AppTokens get tokens {
    final theme = Theme.of(this);
    return theme.extension<AppTokens>() ?? AppTokens.of(theme.brightness);
  }

  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get inflowColor => tokens.inflow;

  Color get outflowColor => tokens.outflow;

  Color get surfaceColor => tokens.surface;

  Color get backgroundColor => tokens.background;

  Color get textPrimary => tokens.textPrimary;

  Color get textSecondary => tokens.textSecondary;

  Color get borderColor => tokens.border;

  Color get controlBorderColor => tokens.controlBorder;

  Color get emiColor => tokens.emi;

  Color get cardPurchaseColor => tokens.cardPurchase;

  Color get warningColor => tokens.warning;

  Color get portfolioColor => tokens.portfolio;

  Color get surfaceElevatedColor => tokens.surfaceElevated;

  Color get fieldFillColor => tokens.fieldFill;

  Color get accentTint => tokens.accentTint;

  LinearGradient get brandGradient => tokens.brandGradient;

  BoxShadow get cardShadow => tokens.cardShadow;

  BoxShadow get softShadow => tokens.softShadow;
}
