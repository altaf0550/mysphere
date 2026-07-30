import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';

class CustomCard extends StatelessWidget {
  const CustomCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.radius,
    this.color,
    this.showAccent = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double? radius;
  final Color? color;
  final bool showAccent;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius ?? AppConstants.cardRadius);
    final surfaceColor = color ?? context.surfaceColor;

    final cardChild = Padding(
      padding: padding,
      child: child,
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: showAccent ? context.brandGradient : null,
        boxShadow: [context.softShadow],
      ),
      child: Material(
        color: showAccent ? Colors.transparent : surfaceColor,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: surfaceColor,
            border: Border.all(
              color: showAccent
                  ? Colors.white.withValues(alpha: context.isDark ? 0.08 : 0.2)
                  : context.borderColor,
            ),
          ),
          child: onTap == null
              ? cardChild
              : InkWell(
                  onTap: onTap,
                  borderRadius: borderRadius,
                  child: cardChild,
                ),
        ),
      ),
    );
  }
}
