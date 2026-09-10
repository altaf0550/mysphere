import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

/// Semantic meaning of a badge, which picks its colour.
enum AppBadgeTone { neutral, positive, negative, warning, info }

/// Small non-interactive status label: "Settled", "Overdue", "SIP live".
///
/// Distinct from [AppChip], which is tappable. A badge only ever reports
/// state, so it never takes an `onTap`.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.icon,
    this.color,
    this.filled = false,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  /// Overrides the tone's colour.
  final Color? color;

  /// Solid background instead of a tint. For badges that must not be missed.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final accent =
        color ??
        switch (tone) {
          AppBadgeTone.neutral => context.textSecondary,
          AppBadgeTone.positive => context.inflowColor,
          AppBadgeTone.negative => context.outflowColor,
          AppBadgeTone.warning => context.warningColor,
          AppBadgeTone.info => context.portfolioColor,
        };

    final foreground = filled ? Colors.white : accent;

    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: filled
              ? accent
              : accent.withValues(alpha: context.isDark ? 0.22 : 0.12),
          borderRadius: AppRadius.brSm,
          border: filled
              ? null
              : Border.all(color: accent.withValues(alpha: 0.32)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: foreground),
              const SizedBox(width: 3),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
