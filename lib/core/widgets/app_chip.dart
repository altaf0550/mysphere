import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

/// Selectable pill, for filters and single-choice rows.
///
/// Material's `ChoiceChip` is themed now, but this exists because the app
/// needs a per-chip accent colour (category chips, direction filters) which
/// `ChipThemeData` can only express globally.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.onTap,
    this.selected = false,
    this.icon,
    this.color,
    this.count,
    this.dense = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? icon;

  /// Accent used when selected. Defaults to the primary accent.
  final Color? color;

  /// Optional trailing count, e.g. the number of matches behind a filter.
  final int? count;

  final bool dense;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? context.inflowColor;
    final foreground = selected ? accent : context.textSecondary;

    return Semantics(
      label: label,
      selected: selected,
      button: onTap != null,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.brPill,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.brPill,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.standard,
              height: dense ? 32 : AppSize.chipHeight,
              padding: EdgeInsets.symmetric(
                horizontal: dense ? AppSpacing.sm : AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? accent.withValues(alpha: context.isDark ? 0.22 : 0.12)
                    : context.surfaceColor,
                borderRadius: AppRadius.brPill,
                border: Border.all(
                  color: selected
                      ? accent.withValues(alpha: 0.6)
                      : context.controlBorderColor,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: dense ? 14 : 16, color: foreground),
                    AppGap.hXxs,
                  ],
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: selected ? accent : context.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (count != null) ...[
                    AppGap.hXxs,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.2)
                            : context.borderColor.withValues(alpha: 0.6),
                        borderRadius: AppRadius.brPill,
                      ),
                      child: Text(
                        '$count',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontally scrolling chip row, with the screen gutter bled to the edges
/// so the first and last chip do not look clipped.
class AppChipBar extends StatelessWidget {
  const AppChipBar({
    super.key,
    required this.children,
    this.padding = AppSpacing.screenPadding,
    this.height = AppSize.chipHeight,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        clipBehavior: Clip.none,
        itemCount: children.length,
        separatorBuilder: (_, _) => AppGap.hXs,
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}
