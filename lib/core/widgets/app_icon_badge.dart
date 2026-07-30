import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize = 20,
    this.accentColor,
    this.isActive = false,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color? accentColor;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? context.inflowColor;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.36),
        color: isActive
            ? accent.withValues(alpha: context.isDark ? 0.18 : 0.12)
            : context.accentTint.withValues(alpha: context.isDark ? 0.5 : 0.7),
        border: Border.all(
          color: isActive
              ? accent.withValues(alpha: context.isDark ? 0.28 : 0.18)
              : context.borderColor.withValues(alpha: 0.7),
        ),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: isActive ? accent : context.textPrimary,
      ),
    );
  }
}
