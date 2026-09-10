import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/widgets/app_card.dart';

/// The app's standard row: leading icon tile, title, subtitle, trailing value.
///
/// Nearly every list in the app — transactions, lend records, investments,
/// settings — is this shape, so it lives here instead of being rebuilt per
/// feature with slightly different padding each time.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.leadingColor,
    this.leading,
    this.trailing,
    this.value,
    this.valueColor,
    this.valueSubtitle,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(AppSpacing.sm),
    this.semanticLabel,
    this.accentEdge,
    this.dense = false,
  });

  final String title;
  final String? subtitle;

  /// Renders inside a tinted square tile. Ignored when [leading] is given.
  final IconData? leadingIcon;
  final Color? leadingColor;

  /// Full control over the leading slot, for logos and avatars.
  final Widget? leading;

  /// Full control over the trailing slot. Ignored when [value] is given.
  final Widget? trailing;

  /// Right-aligned primary value, usually money.
  final String? value;
  final Color? valueColor;

  /// Smaller text under [value].
  final String? valueSubtitle;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final Color? accentEdge;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final accent = leadingColor ?? context.inflowColor;
    final tileSize = dense ? 34.0 : AppSize.iconTile;

    Widget? leadingWidget = leading;
    if (leadingWidget == null && leadingIcon != null) {
      leadingWidget = Container(
        width: tileSize,
        height: tileSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: context.isDark ? 0.22 : 0.12),
          borderRadius: BorderRadius.circular(tileSize * 0.3),
        ),
        child: Icon(leadingIcon, size: dense ? 16 : 19, color: accent),
      );
    }

    Widget? trailingWidget = trailing;
    if (trailingWidget == null && value != null) {
      trailingWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.titleSmall?.copyWith(
              color: valueColor ?? context.textPrimary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (valueSubtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              valueSubtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.labelSmall?.copyWith(color: context.textSecondary),
            ),
          ],
        ],
      );
    }

    return AppCard(
      onTap: onTap,
      onLongPress: onLongPress,
      padding: padding,
      radius: AppRadius.lg,
      elevation: AppCardElevation.flat,
      accentEdge: accentEdge,
      semanticLabel:
          semanticLabel ??
          [title, subtitle, value].whereType<String>().join(', '),
      child: Row(
        children: [
          if (leadingWidget != null) ...[leadingWidget, AppGap.hSm],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.titleSmall,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailingWidget != null) ...[AppGap.hXs, trailingWidget],
        ],
      ),
    );
  }
}
