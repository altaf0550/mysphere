import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The physical details that make a rendered card read as a card: the EMV
/// contact plate and the contactless indicator. Both are painted rather than
/// shipped as assets so they scale cleanly and pick up the card's own tint.

/// EMV chip — a gold contact plate with the characteristic contact traces.
class EmvChip extends StatelessWidget {
  const EmvChip({super.key, this.width = 34, this.tint});

  final double width;

  /// Optional override for the plate's base colour. Defaults to gold.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    // Real EMV contact plates are close to 4:3.
    return CustomPaint(
      size: Size(width, width * 0.76),
      painter: _EmvChipPainter(tint: tint ?? const Color(0xFFD4AF62)),
    );
  }
}

class _EmvChipPainter extends CustomPainter {
  const _EmvChipPainter({required this.tint});

  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height * 0.18),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(tint, Colors.white, 0.45)!,
            tint,
            Color.lerp(tint, Colors.black, 0.28)!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    // Contact traces: a centre island with fingers running to each edge.
    final trace = Paint()
      ..color = Color.lerp(tint, Colors.black, 0.42)!.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, size.width * 0.028);

    final islandWidth = size.width * 0.44;
    final islandHeight = size.height * 0.42;
    final island = Rect.fromCenter(
      center: rect.center,
      width: islandWidth,
      height: islandHeight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(island, Radius.circular(size.height * 0.08)),
      trace,
    );

    // Two fingers to the left edge and two to the right.
    for (final dy in [
      island.top + islandHeight * 0.3,
      island.bottom - islandHeight * 0.3,
    ]) {
      canvas.drawLine(Offset(rect.left, dy), Offset(island.left, dy), trace);
      canvas.drawLine(Offset(island.right, dy), Offset(rect.right, dy), trace);
    }
    // One finger to the top edge and one to the bottom.
    canvas.drawLine(
      Offset(rect.center.dx, rect.top),
      Offset(rect.center.dx, island.top),
      trace,
    );
    canvas.drawLine(
      Offset(rect.center.dx, island.bottom),
      Offset(rect.center.dx, rect.bottom),
      trace,
    );
  }

  @override
  bool shouldRepaint(_EmvChipPainter old) => old.tint != tint;
}

/// Contactless payment indicator — four nested arcs opening to the right.
class ContactlessGlyph extends StatelessWidget {
  const ContactlessGlyph({
    super.key,
    this.size = 18,
    this.color = Colors.white,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size * 0.8, size),
      painter: _ContactlessPainter(color: color),
      // The mark is decorative next to an explicit network logo, so it is
      // announced only where it carries meaning.
      isComplex: false,
    );
  }
}

class _ContactlessPainter extends CustomPainter {
  const _ContactlessPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = math.max(1.2, size.height * 0.1);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    // Arcs share a centre off the left edge so they nest and open rightwards.
    final center = Offset(-size.width * 0.35, size.height / 2);
    const sweep = math.pi * 0.52;
    final start = -sweep / 2;

    for (var i = 1; i <= 4; i++) {
      final radius = size.width * (0.32 + i * 0.26);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint..color = color.withValues(alpha: 0.45 + i * 0.14),
      );
    }
  }

  @override
  bool shouldRepaint(_ContactlessPainter old) => old.color != color;
}

/// The soft light sweep across a card face.
class CardSheen extends StatelessWidget {
  const CardSheen({super.key, this.opacity = 1.0});

  /// Scales the whole effect, so a darker variant can dial it back.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          // Broad diagonal highlight.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Colors.white.withValues(alpha: 0.14 * opacity),
                    Colors.white.withValues(alpha: 0.02 * opacity),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.35, 0.7],
                ),
              ),
            ),
          ),
          // Bloom behind the top-right corner.
          Positioned(
            right: -60,
            top: -80,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.16 * opacity),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Counterweight at the bottom-left, keeps the face from feeling
          // lit from one side only.
          Positioned(
            left: -70,
            bottom: -90,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.10 * opacity),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
