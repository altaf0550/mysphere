import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';

/// One option in an [showAppOptionSheet].
class AppSheetOption<T> {
  const AppSheetOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.color,
    this.leading,
    this.trailing,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  /// Tints the leading icon tile, for categories and payment methods.
  final Color? color;

  /// Overrides the icon tile entirely, for logos and avatars.
  final Widget? leading;

  final Widget? trailing;
  final bool enabled;
}

/// Show a titled sheet wrapping arbitrary content.
///
/// Thin alias for [AppDialogManager.showBottomSheet] so feature code has one
/// obvious entry point and no reason to reach for `showModalBottomSheet`.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  bool isDismissible = true,
}) {
  return AppDialogManager.showBottomSheet<T>(
    context,
    title: title,
    child: child,
    isDismissible: isDismissible,
  );
}

/// Pick one value from a list.
///
/// Replaces the hand-rolled `showModalBottomSheet` + `ListView` of `ListTile`s
/// that add-transaction and investments each had their own version of. Returns
/// null when dismissed without choosing.
Future<T?> showAppOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<AppSheetOption<T>> options,
  T? selected,
  String? emptyMessage,
}) {
  return showAppSheet<T>(
    context,
    title: title,
    child: _OptionSheetBody<T>(
      options: options,
      selected: selected,
      emptyMessage: emptyMessage,
    ),
  );
}

class _OptionSheetBody<T> extends StatelessWidget {
  const _OptionSheetBody({
    required this.options,
    this.selected,
    this.emptyMessage,
  });

  final List<AppSheetOption<T>> options;
  final T? selected;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Text(
          emptyMessage ?? 'Nothing to choose from yet.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: context.textSecondary),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.5,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in options)
              _OptionRow<T>(
                option: option,
                isSelected: selected != null && option.value == selected,
              ),
          ],
        ),
      ),
    );
  }
}

class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({required this.option, required this.isSelected});

  final AppSheetOption<T> option;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final accent = option.color ?? context.inflowColor;
    final enabled = option.enabled;

    Widget? leading = option.leading;
    if (leading == null && option.icon != null) {
      leading = Container(
        width: AppSize.iconTile,
        height: AppSize.iconTile,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: context.isDark ? 0.22 : 0.12),
          borderRadius: BorderRadius.circular(AppSize.iconTile * 0.3),
        ),
        child: Icon(option.icon, size: 19, color: accent),
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: option.label,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: enabled ? () => Navigator.of(context).pop(option.value) : null,
          borderRadius: AppRadius.brLg,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.standard,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: isSelected ? context.accentTint : Colors.transparent,
              borderRadius: AppRadius.brLg,
            ),
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: Row(
                children: [
                  if (leading != null) ...[leading, AppGap.hSm],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          option.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                        ),
                        if (option.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            option.subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (option.trailing != null) ...[
                    AppGap.hXs,
                    option.trailing!,
                  ] else if (isSelected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 20,
                      color: context.inflowColor,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
