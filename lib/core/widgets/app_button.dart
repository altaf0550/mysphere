import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/widgets/mpaise_lottie.dart';

/// Visual weight of a button, which is also its meaning.
enum AppButtonVariant {
  /// The one action the screen exists for. At most one per view.
  primary,

  /// A real alternative to the primary action.
  secondary,

  /// Low-commitment actions: "Skip", "Learn more".
  tertiary,

  /// Anything that destroys data. Always confirm first.
  destructive,
}

enum AppButtonSize { small, medium, large }

/// The app's button.
///
/// Replaces the hand-rolled gradient/scale button that was copied around the
/// codebase. Sizes come from [AppSize] and the press animation from
/// [AppMotion], so every button in the app feels identical under the thumb.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.isLoading = false,
    this.fullWidth = true,
    this.color,
    this.semanticLabel,
  });

  /// Convenience constructors, so call sites read as the intent rather than a
  /// bag of flags.
  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.size = AppButtonSize.large,
    this.isLoading = false,
    this.fullWidth = true,
    this.color,
    this.semanticLabel,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.tertiary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.size = AppButtonSize.medium,
    this.isLoading = false,
    this.fullWidth = false,
    this.color,
    this.semanticLabel,
  }) : variant = AppButtonVariant.tertiary;

  const AppButton.destructive({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.size = AppButtonSize.large,
    this.isLoading = false,
    this.fullWidth = true,
    this.color,
    this.semanticLabel,
  }) : variant = AppButtonVariant.destructive;

  final String label;

  /// Null disables the button. A loading button is also non-interactive, so
  /// double-taps cannot fire the action twice.
  final VoidCallback? onPressed;

  final IconData? icon;
  final IconData? trailingIcon;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final bool isLoading;
  final bool fullWidth;

  /// Overrides the variant's accent, for the rare branded action.
  final Color? color;

  final String? semanticLabel;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  var _pressed = false;

  bool get _interactive => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (!_interactive || _pressed == value) return;
    setState(() => _pressed = value);
  }

  double get _height => switch (widget.size) {
    AppButtonSize.small => AppSize.buttonHeightSm,
    AppButtonSize.medium => AppSize.buttonHeightMd,
    AppButtonSize.large => AppSize.buttonHeightLg,
  };

  double get _horizontalPadding => switch (widget.size) {
    AppButtonSize.small => AppSpacing.sm,
    AppButtonSize.medium => AppSpacing.md,
    AppButtonSize.large => AppSpacing.lg,
  };

  double get _radius => switch (widget.size) {
    AppButtonSize.small => AppRadius.md,
    AppButtonSize.medium => AppRadius.lg,
    AppButtonSize.large => AppRadius.xl,
  };

  double get _iconSize => widget.size == AppButtonSize.small ? 16 : 18;

  @override
  Widget build(BuildContext context) {
    final accent =
        widget.color ??
        switch (widget.variant) {
          AppButtonVariant.primary => context.inflowColor,
          AppButtonVariant.secondary => context.textPrimary,
          AppButtonVariant.tertiary => context.portfolioColor,
          AppButtonVariant.destructive => context.outflowColor,
        };

    final filled =
        widget.variant == AppButtonVariant.primary ||
        widget.variant == AppButtonVariant.destructive;
    final outlined = widget.variant == AppButtonVariant.secondary;

    final Color background;
    final Color foreground;
    final BoxBorder? border;

    // Loading keeps the action color so the spinner is visible. Disabled is
    // the only state that should wash out to gray.
    if (!_interactive && !widget.isLoading) {
      background = filled ? context.borderColor : Colors.transparent;
      foreground = context.textSecondary;
      border = outlined ? Border.all(color: context.borderColor) : null;
    } else if (filled) {
      background = accent;
      foreground = Colors.white;
      border = null;
    } else if (outlined) {
      background = context.surfaceElevatedColor;
      foreground = accent;
      border = Border.all(color: context.borderColor);
    } else {
      background = Colors.transparent;
      foreground = accent;
      border = null;
    }

    final textStyle =
        (widget.size == AppButtonSize.small
                ? Theme.of(context).textTheme.labelLarge
                : Theme.of(context).textTheme.titleSmall)
            ?.copyWith(color: foreground, fontWeight: FontWeight.w700);

    Widget content = Row(
      mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading)
          MpaiseLottie(
            MpaiseMotion.button,
            size: widget.size == AppButtonSize.small ? 20 : 24,
            onDark: filled || context.isDark,
          )
        else if (widget.icon != null)
          Icon(widget.icon, size: _iconSize, color: foreground),
        if (widget.isLoading || widget.icon != null) AppGap.hXs,
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textStyle,
          ),
        ),
        if (widget.trailingIcon != null) ...[
          AppGap.hXs,
          Icon(widget.trailingIcon, size: _iconSize, color: foreground),
        ],
      ],
    );

    content = AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      height: _height,
      padding: EdgeInsets.symmetric(horizontal: _horizontalPadding),
      decoration: BoxDecoration(
        color: background,
        border: border,
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: filled && (_interactive || widget.isLoading)
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: _pressed ? 0.12 : 0.26),
                  blurRadius: _pressed ? 6 : 14,
                  offset: Offset(0, _pressed ? 2 : 6),
                ),
              ]
            : null,
      ),
      child: content,
    );

    return Semantics(
      label: widget.semanticLabel,
      button: true,
      enabled: _interactive,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(_radius),
            child: InkWell(
              onTap: _interactive ? widget.onPressed : null,
              borderRadius: BorderRadius.circular(_radius),
              child: AnimatedScale(
                scale: _pressed ? 0.97 : 1.0,
                duration: AppMotion.instant,
                curve: AppMotion.standard,
                child: widget.fullWidth
                    ? SizedBox(width: double.infinity, child: content)
                    : content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
