import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const lightBackground = Color(0xFFF8F9FA);
  static const lightSurface = Color(0xFFFFFFFF);
  // Semantic colours used as small text must clear WCAG AA (4.5:1) against
  // both surface and background. The previous teal/amber/orange sat at ~3.2–3.7
  // and failed as labels even though they passed as large fills.
  static const lightInflow = Color(0xFF0F766E);
  static const lightOutflow = Color(0xFFBE123C);
  static const lightTextPrimary = Color(0xFF0F172A);
  static const lightTextSecondary = Color(0xFF64748B);
  static const lightBorder = Color(0xFFCBD5E1);
  static const lightEmi = Color(0xFFB45309);
  static const lightCardPurchase = Color(0xFF4338CA);
  static const lightWarning = Color(0xFFC2410C);
  static const lightPortfolio = Color(0xFF4F46E5);

  /// Outline of tappable controls (fields, chips). WCAG 1.4.11 needs 3:1
  /// against the adjacent surface; [lightBorder] is decorative and stays lighter.
  static const lightControlBorder = Color(0xFF7B8A9E);

  /// A surface that sits above [lightSurface] — nested cards, sheet headers.
  static const lightSurfaceElevated = Color(0xFFFDFEFF);

  /// Recessed input fill. Distinct from [lightSurface] so a field reads as a
  /// field even before its border is noticed.
  static const lightFieldFill = Color(0xFFF1F5F9);

  /// Low-saturation wash of the primary accent, for selected states.
  static const lightAccentTint = Color(0xFFE8F7F5);

  static const darkBackground = Color(0xFF0F172A);
  static const darkSurface = Color(0xFF1E293B);
  static const darkInflow = Color(0xFF10B981);
  static const darkOutflow = Color(0xFFFB7185);
  static const darkTextPrimary = Color(0xFFF8FAFC);
  static const darkTextSecondary = Color(0xFF94A3B8);
  static const darkBorder = Color(0xFF475569);
  static const darkControlBorder = Color(0xFF64748B);
  static const darkEmi = Color(0xFFFBBF24);
  static const darkCardPurchase = Color(0xFF818CF8);
  static const darkWarning = Color(0xFFFB923C);
  static const darkPortfolio = Color(0xFFA78BFA);

  static const darkSurfaceElevated = Color(0xFF243244);
  static const darkFieldFill = Color(0xFF182536);
  static const darkAccentTint = Color(0xFF112A2B);

  static const chartColors = [
    Color(0xFF0D9488),
    Color(0xFFF97316),
    Color(0xFF1E40AF),
    Color(0xFF38BDF8),
    Color(0xFFE11D48),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF64748B),
  ];

  /// Distinct palette for month outflow buckets (Home + Analytics).
  static const outflowSpend = Color(0xFF0F766E);
  static const outflowCardBills = Color(0xFF1D4ED8);
  static const outflowGiven = Color(0xFFEA580C);
  static const outflowDebt = Color(0xFFE11D48);
  static const outflowInvested = Color(0xFF7C3AED);
  static const outflowGoals = Color(0xFFDB2777);
}
