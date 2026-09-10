import 'package:flutter/material.dart';
import 'package:mysphere/core/widgets/app_button.dart';

/// Forwards to [AppButton], which is the real implementation.
///
/// Kept so the ~40 existing call sites keep working; new code should use
/// [AppButton] directly, which also offers the destructive and tertiary
/// variants this wrapper cannot express.
class AnimatedButton extends StatelessWidget {
  const AnimatedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isOutlined = false,
    this.expand = true,
    this.color,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isOutlined;
  final bool expand;
  final Color? color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      isLoading: isLoading,
      variant: isOutlined
          ? AppButtonVariant.secondary
          : AppButtonVariant.primary,
      size: compact ? AppButtonSize.medium : AppButtonSize.large,
      fullWidth: expand,
      color: color,
    );
  }
}
