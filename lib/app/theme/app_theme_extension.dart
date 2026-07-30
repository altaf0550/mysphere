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

  Color get surfaceElevatedColor =>
      isDark ? const Color(0xFF243244) : const Color(0xFFFDFEFF);

  Color get accentTint =>
      isDark ? const Color(0xFF112A2B) : const Color(0xFFE8F7F5);

  LinearGradient get brandGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF10B981), Color(0xFF8B5CF6)]
            : const [Color(0xFF0D9488), Color(0xFF4F46E5)],
      );

  BoxShadow get cardShadow => BoxShadow(
        color: const Color(0xFF0F172A).withValues(alpha: isDark ? 0.2 : 0.04),
        blurRadius: 4,
        offset: const Offset(0, 2),
      );

  BoxShadow get softShadow => BoxShadow(
        color: const Color(0xFF020617).withValues(alpha: isDark ? 0.22 : 0.08),
        blurRadius: isDark ? 18 : 14,
        offset: const Offset(0, 8),
      );
}
