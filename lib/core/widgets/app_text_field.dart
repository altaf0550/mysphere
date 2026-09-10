import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

enum AppTextFieldVariant {
  /// Bordered and filled. The default.
  standard,

  /// Larger type for money entry.
  amount,

  /// No border or fill, for fields embedded in a card or app bar.
  minimal,
}

/// The app's text input.
///
/// Adds the states the previous version had no way to express — error, helper
/// text and disabled — while keeping the same constructor surface so existing
/// call sites are unaffected.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.icon,
    this.iconColor,
    this.suffixIcon,
    this.prefixText,
    this.obscureText = false,
    this.keyboardType,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.autofocus = false,
    this.readOnly = false,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
    this.style,
    this.variant = AppTextFieldVariant.standard,
    this.onChanged,
    this.onTap,
    this.dense = false,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
    this.semanticLabel,
  });

  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final IconData? icon;
  final Color? iconColor;
  final Widget? suffixIcon;
  final String? prefixText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final bool autofocus;
  final bool readOnly;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final TextStyle? style;
  final AppTextFieldVariant variant;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool dense;

  /// Non-null puts the field in its error state and shows the message below.
  final String? errorText;

  /// Guidance under the field. Hidden while [errorText] is showing, since
  /// stacking both is noise when the user needs to fix something.
  final String? helperText;

  /// False greys the field out and blocks input. Different from [readOnly],
  /// which stays focusable for fields that open a picker on tap.
  final bool enabled;

  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final String? semanticLabel;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _ownedNode;
  bool _focused = false;

  FocusNode get _node => widget.focusNode ?? (_ownedNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocus);
      _ownedNode?.removeListener(_onFocus);
      _node.addListener(_onFocus);
    }
  }

  void _onFocus() {
    if (!mounted) return;
    final focused = _node.hasFocus;
    if (focused != _focused) setState(() => _focused = focused);
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_onFocus);
    _ownedNode?.removeListener(_onFocus);
    _ownedNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final accent = widget.iconColor ?? context.inflowColor;
    final isMinimal = widget.variant == AppTextFieldVariant.minimal;
    final isAmount = widget.variant == AppTextFieldVariant.amount;
    final isMultiline = widget.maxLines > 1;
    final hasError = widget.errorText != null;
    final enabled = widget.enabled;

    final borderRadius = BorderRadius.circular(
      isMinimal ? AppRadius.md : AppRadius.xl,
    );

    // Error outranks focus: if the value is wrong, that is what the border
    // should be saying regardless of where the caret is.
    final Color borderColor;
    if (!enabled) {
      borderColor = context.borderColor.withValues(alpha: 0.5);
    } else if (hasError) {
      borderColor = context.outflowColor;
    } else if (_focused) {
      borderColor = accent;
    } else {
      borderColor = context.controlBorderColor;
    }

    final fillColor = isMinimal
        ? Colors.transparent
        : enabled
        ? context.fieldFillColor
        : context.fieldFillColor.withValues(alpha: 0.5);

    final iconColor = !enabled
        ? context.textSecondary.withValues(alpha: 0.5)
        : hasError
        ? context.outflowColor
        : _focused
        ? accent
        : context.textSecondary;

    final glowColor = hasError ? context.outflowColor : accent;

    final field = AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      decoration: isMinimal
          ? null
          : BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: _focused && enabled
                  ? [
                      BoxShadow(
                        color: glowColor.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
      child: TextField(
        controller: widget.controller,
        focusNode: _node,
        enabled: enabled,
        obscureText: widget.obscureText,
        keyboardType:
            widget.keyboardType ??
            (isAmount
                ? const TextInputType.numberWithOptions(decimal: true)
                : null),
        autofillHints: enabled ? widget.autofillHints : null,
        textCapitalization: widget.textCapitalization,
        maxLength: widget.maxLength,
        maxLines: widget.maxLines,
        minLines: widget.minLines,
        autofocus: widget.autofocus,
        readOnly: widget.readOnly,
        inputFormatters: widget.inputFormatters,
        textAlign: widget.textAlign,
        textInputAction: widget.textInputAction,
        onSubmitted: widget.onSubmitted,
        style:
            widget.style ??
            (isAmount ? theme.titleMedium : theme.bodyMedium)?.copyWith(
              fontWeight: widget.dense || isMultiline
                  ? FontWeight.w400
                  : FontWeight.w500,
              height: isMultiline ? 1.45 : null,
              color: enabled
                  ? context.textPrimary
                  : context.textSecondary.withValues(alpha: 0.7),
            ),
        onChanged: widget.onChanged,
        onTap: widget.onTap,
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          counterText: '',
          filled: true,
          fillColor: fillColor,
          // The message is rendered below the container instead, so the field
          // height does not jump when an error appears.
          errorText: null,
          prefixText: widget.prefixText,
          prefixStyle:
              widget.style ??
              theme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: enabled ? context.textPrimary : context.textSecondary,
              ),
          alignLabelWithHint: isMultiline,
          prefixIcon: widget.icon == null
              ? null
              : Align(
                  alignment: isMultiline
                      ? Alignment.topCenter
                      : Alignment.center,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Padding(
                    padding: EdgeInsets.only(top: isMultiline ? 12 : 0),
                    child: Icon(
                      widget.icon,
                      size: isMultiline ? 18 : 20,
                      color: iconColor,
                    ),
                  ),
                ),
          suffixIcon: widget.suffixIcon,
          labelStyle: theme.bodySmall?.copyWith(
            color: iconColor,
            fontWeight: FontWeight.w500,
          ),
          hintStyle: theme.bodyMedium?.copyWith(
            color: context.textSecondary.withValues(alpha: 0.65),
            fontWeight: FontWeight.w400,
            height: isMultiline ? 1.45 : null,
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: widget.icon == null ? AppSpacing.md : AppSpacing.sm,
            vertical: widget.dense
                ? 10
                : isMultiline
                ? 14
                : isAmount
                ? 18
                : AppSpacing.md,
          ),
          border: _outline(borderRadius, borderColor, isMinimal),
          enabledBorder: _outline(borderRadius, borderColor, isMinimal),
          disabledBorder: _outline(borderRadius, borderColor, isMinimal),
          focusedBorder: _outline(
            borderRadius,
            borderColor,
            isMinimal,
            width: isMinimal ? 0 : 2,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
        ),
      ),
    );

    final message = widget.errorText ?? widget.helperText;
    if (message == null) {
      return widget.semanticLabel == null
          ? field
          : Semantics(
              label: widget.semanticLabel,
              textField: true,
              child: field,
            );
    }

    final annotated = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        field,
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.sm,
            top: AppSpacing.xxs,
          ),
          child: Row(
            children: [
              if (hasError) ...[
                Icon(
                  Icons.error_outline_rounded,
                  size: 13,
                  color: context.outflowColor,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  message,
                  style: theme.bodySmall?.copyWith(
                    color: hasError
                        ? context.outflowColor
                        : context.textSecondary,
                    fontWeight: hasError ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: annotated,
    );
  }

  OutlineInputBorder _outline(
    BorderRadius radius,
    Color color,
    bool isMinimal, {
    double width = 1,
  }) {
    return OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: isMinimal ? Colors.transparent : color,
        width: width,
      ),
    );
  }
}
