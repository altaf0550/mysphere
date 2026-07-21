import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius,
    this.blur = 12,
    this.opacity = 0.85,
  });

  final Widget child;
  final EdgeInsets padding;
  final double? radius;
  final double blur;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(
      radius ?? AppConstants.cardRadius,
    );
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: context.surfaceColor.withValues(alpha: opacity),
            borderRadius: borderRadius,
            border: Border.all(
              color: context.borderColor.withValues(alpha: 0.6),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
