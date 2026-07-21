import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_colors.dart';

extension AppThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get inflowColor =>
      isDark ? AppColors.darkInflow : AppColors.lightInflow;

  Color get outflowColor =>
      isDark ? AppColors.darkOutflow : AppColors.lightOutflow;

  Color get surfaceColor =>
      isDark ? AppColors.darkSurface : AppColors.lightSurface;

  Color get backgroundColor =>
      isDark ? AppColors.darkBackground : AppColors.lightBackground;

  Color get textPrimary =>
      isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

  Color get textSecondary =>
      isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

  Color get borderColor =>
      isDark ? AppColors.darkBorder : AppColors.lightBorder;

  Color get emiColor =>
      isDark ? AppColors.darkEmi : AppColors.lightEmi;

  Color get cardPurchaseColor =>
      isDark ? AppColors.darkCardPurchase : AppColors.lightCardPurchase;

  Color get warningColor =>
      isDark ? AppColors.darkWarning : AppColors.lightWarning;

  Color get portfolioColor =>
      isDark ? AppColors.darkPortfolio : AppColors.lightPortfolio;

  BoxShadow get cardShadow => BoxShadow(
        color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.2 : 0.04),
        blurRadius: 4,
        offset: const Offset(0, 2),
      );
}
