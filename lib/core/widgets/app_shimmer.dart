import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

/// Sliding highlight over placeholder shapes while a screen loads.
class AppShimmer extends StatefulWidget {
  const AppShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final base = isDark ? const Color(0xFF243447) : const Color(0xFFE4EAF2);
    final highlight = isDark ? const Color(0xFF3A4D63) : const Color(0xFFF7FAFD);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [base, highlight, base],
              stops: const [0.25, 0.5, 0.75],
              transform: _SlidingGradientTransform(_controller.value),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform(this.percent);

  final double percent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * (percent * 2 - 1), 0, 0);
  }
}

class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 16,
    this.radius = 10,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class ShimmerCircle extends StatelessWidget {
  const ShimmerCircle({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Placeholder that matches transaction / record list rows.
class ShimmerListTile extends StatelessWidget {
  const ShimmerListTile({
    super.key,
    this.height = 72,
    this.radius = 16,
    this.leadingSize = 44,
  });

  final double height;
  final double radius;
  final double leadingSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: context.borderColor.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          ShimmerBox(width: leadingSize, height: leadingSize, radius: 12),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ShimmerBox(width: 140, height: 12, radius: 6),
                SizedBox(height: 8),
                ShimmerBox(width: 88, height: 10, radius: 5),
              ],
            ),
          ),
          const ShimmerBox(width: 64, height: 12, radius: 6),
        ],
      ),
    );
  }
}

class ShimmerTileList extends StatelessWidget {
  const ShimmerTileList({
    super.key,
    this.itemCount = 8,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 100),
    this.itemHeight = 72,
  });

  final int itemCount;
  final EdgeInsets padding;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => ShimmerListTile(height: itemHeight),
      ),
    );
  }
}

class ShimmerSummaryRow extends StatelessWidget {
  const ShimmerSummaryRow({super.key, this.height = 78});

  final double height;

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Row(
        children: [
          Expanded(child: ShimmerBox(height: height, radius: 16)),
          const SizedBox(width: 12),
          Expanded(child: ShimmerBox(height: height, radius: 16)),
        ],
      ),
    );
  }
}
