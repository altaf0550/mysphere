import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

class AnimatedButton extends StatefulWidget {
  const AnimatedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.isOutlined = false,
    this.expand = true,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool isOutlined;
  final bool expand;
  final Color? color;

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.inflowColor;
    final child = AnimatedScale(
      scale: _pressed ? 0.96 : 1,
      duration: const Duration(milliseconds: 100),
      child: widget.isOutlined
          ? OutlinedButton.icon(
              onPressed: widget.isLoading ? null : widget.onPressed,
              icon: _buildIcon(color),
              label: _buildLabel(),
            )
          : FilledButton.icon(
              onPressed: widget.isLoading ? null : widget.onPressed,
              style: FilledButton.styleFrom(backgroundColor: color),
              icon: _buildIcon(Colors.white),
              label: _buildLabel(color: Colors.white),
            ),
    );

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: widget.expand ? SizedBox(width: double.infinity, child: child) : child,
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _buildIcon(Color color) {
    if (widget.isLoading) {
      return SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: color,
        ),
      );
    }
    if (widget.icon != null) return Icon(widget.icon, size: 18);
    return const SizedBox.shrink();
  }

  Widget _buildLabel({Color? color}) {
    return Text(widget.label, style: TextStyle(color: color));
  }
}
