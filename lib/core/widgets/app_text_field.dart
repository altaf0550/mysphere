import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

enum AppTextFieldVariant { standard, amount, minimal }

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

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
  }

  void _onFocus() => setState(() => _focused = _focusNode.hasFocus);

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.iconColor ?? context.inflowColor;
    final isMinimal = widget.variant == AppTextFieldVariant.minimal;
    final isAmount = widget.variant == AppTextFieldVariant.amount;
    final isMultiline = widget.maxLines > 1;

    final borderRadius = BorderRadius.circular(isMinimal ? 14 : 18);
    final borderColor = _focused
        ? accent
        : context.borderColor.withValues(alpha: context.isDark ? 0.9 : 1);

    final fillColor = isMinimal
        ? Colors.transparent
        : (context.isDark
            ? const Color(0xFF182536)
            : const Color(0xFFFDFEFF));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: isMinimal
          ? null
          : BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: _focused
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType ??
            (isAmount
                ? const TextInputType.numberWithOptions(decimal: true)
                : null),
        autofillHints: widget.autofillHints,
        textCapitalization: widget.textCapitalization,
        maxLength: widget.maxLength,
        maxLines: widget.maxLines,
        minLines: widget.minLines,
        autofocus: widget.autofocus,
        readOnly: widget.readOnly,
        inputFormatters: widget.inputFormatters,
        textAlign: widget.textAlign,
        style: widget.style ??
            Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight:
                      widget.dense || isMultiline ? FontWeight.w400 : FontWeight.w500,
                  height: isMultiline ? 1.45 : null,
                  color: context.textPrimary,
                ),
        onChanged: widget.onChanged,
        onTap: widget.onTap,
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          counterText: '',
          filled: true,
          fillColor: fillColor,
          prefixText: widget.prefixText,
          prefixStyle: widget.style ??
              Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
          alignLabelWithHint: isMultiline,
          prefixIcon: widget.icon == null
              ? null
              : Align(
                  alignment:
                      isMultiline ? Alignment.topCenter : Alignment.center,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Padding(
                    padding: EdgeInsets.only(top: isMultiline ? 12 : 0),
                    child: Icon(
                      widget.icon,
                      size: isMultiline ? 18 : 20,
                      color: _focused ? accent : context.textSecondary,
                    ),
                  ),
                ),
          suffixIcon: widget.suffixIcon,
          labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _focused ? accent : context.textSecondary,
                fontWeight: FontWeight.w500,
              ),
          hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.textSecondary.withValues(alpha: 0.65),
                fontWeight: FontWeight.w400,
                height: isMultiline ? 1.45 : null,
              ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: widget.icon == null ? 16 : 12,
            vertical: widget.dense
                ? 10
                : isMultiline
                    ? 14
                    : isAmount
                        ? 18
                        : 16,
          ),
          border: OutlineInputBorder(
            borderRadius: borderRadius,
            borderSide: BorderSide(
              color: isMinimal ? Colors.transparent : borderColor,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: borderRadius,
            borderSide: BorderSide(
              color: isMinimal ? Colors.transparent : borderColor,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: borderRadius,
            borderSide: BorderSide(
              color: isMinimal ? Colors.transparent : accent,
              width: isMinimal ? 0 : 2,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
        ),
      ),
    );
  }
}
