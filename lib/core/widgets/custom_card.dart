import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/widgets/app_card.dart';

/// Forwards to [AppCard], which is the real implementation.
///
/// Kept so the ~40 existing call sites keep working; new code should use
/// [AppCard] directly.
class CustomCard extends StatelessWidget {
  const CustomCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.radius,
    this.color,
    this.showAccent = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double? radius;
  final Color? color;

  /// Fills the card with the brand gradient instead of a flat surface.
  final bool showAccent;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: padding,
      onTap: onTap,
      radius: radius ?? AppRadius.lg,
      color: color,
      gradient: showAccent ? context.brandGradient : null,
      borderColor: showAccent
          ? Colors.white.withValues(alpha: context.isDark ? 0.08 : 0.2)
          : null,
      child: child,
    );
  }
}
