import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mysphere/core/brand/card_brand.dart';

/// Background treatment for a card face. Each bank gets one so a wallet of
/// mixed issuers is readable at a glance, the way a real stack of Indian cards
/// is — SBI's mandala, HDFC's chevrons, Axis's energy waves, ICICI's gem.
enum CardFaceMotif {
  mandala,
  filigree,
  honeycomb,
  chevrons,
  waves,
  gem,
  shards,
  mesh,
  diagonal,
}

/// Motif for a brand. Unknown banks hash onto the same set so two cards from
/// the same unlisted bank still match.
CardFaceMotif motifForBrand(BankBrand brand) {
  return switch (brand.id) {
    'sbi' || 'union' || 'indian' => CardFaceMotif.mandala,
    'hdfc' || 'standard-chartered' || 'federal' => CardFaceMotif.chevrons,
    'icici' || 'idfc-first' || 'rbl' => CardFaceMotif.gem,
    'axis' || 'canara' || 'au' => CardFaceMotif.waves,
    'indusind' || 'citi' || 'kotak' => CardFaceMotif.mesh,
    'pnb' || 'bandhan' || 'bob' => CardFaceMotif.filigree,
    'yes' || 'idbi' => CardFaceMotif.honeycomb,
    'hsbc' || 'amex-bank' => CardFaceMotif.diagonal,
    _ =>
      CardFaceMotif.values[_stableHash(brand.id) % CardFaceMotif.values.length],
  };
}

int _stableHash(String s) {
  var h = 0;
  for (final unit in s.codeUnits) {
    h = (h * 31 + unit) & 0x1FFFFFFF;
  }
  return h;
}

/// Paints the issuer pattern over a card's gradient. The painter is the
/// texture layer only — logos, chip and type sit in the widget tree above it.
class CardFaceMotifPainter extends CustomPainter {
  const CardFaceMotifPainter({
    required this.motif,
    required this.ink,
    required this.accent,
  });

  final CardFaceMotif motif;

  /// Hairline colour, usually a faint white/brand mix.
  final Color ink;

  /// Stronger brand colour for motifs that need a metallic or neon pass.
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    switch (motif) {
      case CardFaceMotif.mandala:
        _mandala(canvas, size);
      case CardFaceMotif.filigree:
        _filigree(canvas, size);
      case CardFaceMotif.honeycomb:
        _honeycomb(canvas, size);
      case CardFaceMotif.chevrons:
        _chevrons(canvas, size);
      case CardFaceMotif.waves:
        _waves(canvas, size);
      case CardFaceMotif.gem:
        _gem(canvas, size);
      case CardFaceMotif.shards:
        _shards(canvas, size);
      case CardFaceMotif.mesh:
        _mesh(canvas, size);
      case CardFaceMotif.diagonal:
        _diagonal(canvas, size);
    }
    canvas.restore();
  }

  Paint get _stroke => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = ink
    ..isAntiAlias = true;

  void _mandala(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.28, size.height * 0.48);
    final maxR = size.shortestSide * 0.92;
    final paint = _stroke;
    for (var i = 1; i <= 7; i++) {
      paint
        ..strokeWidth = i == 4 ? 1.4 : 0.8
        ..color = ink.withValues(alpha: (ink.a) * (0.35 + i * 0.08));
      canvas.drawCircle(origin, maxR * (i / 7), paint);
    }
    const petals = 16;
    for (var i = 0; i < petals; i++) {
      final a = i * (math.pi * 2 / petals);
      final inner = maxR * 0.18;
      final outer = maxR * 0.86;
      canvas.drawLine(
        origin + Offset(math.cos(a) * inner, math.sin(a) * inner),
        origin + Offset(math.cos(a) * outer, math.sin(a) * outer),
        paint..strokeWidth = 0.7,
      );
    }
    // Tiny rupee-like ticks on the mid ring, the SBI SimplySAVE cue.
    final tickR = maxR * 0.52;
    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ink.withValues(alpha: ink.a * 0.85)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i * (math.pi * 2 / 12) + 0.2;
      final p = origin + Offset(math.cos(a) * tickR, math.sin(a) * tickR);
      canvas.drawLine(p.translate(-3, -4), p.translate(3, -4), tick);
      canvas.drawLine(p.translate(0, -4), p.translate(0, 5), tick);
    }
  }

  void _filigree(Canvas canvas, Size size) {
    final metal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..color = accent.withValues(alpha: 0.55)
      ..isAntiAlias = true;
    final center = Offset(size.width * 0.22, size.height * 0.5);
    for (var ring = 1; ring <= 5; ring++) {
      final r = size.shortestSide * (0.08 * ring + 0.12);
      canvas.drawCircle(center, r, metal);
      const lobes = 10;
      for (var i = 0; i < lobes; i++) {
        final a = i * (math.pi * 2 / lobes) + ring * 0.12;
        final lobe = Offset(
          center.dx + math.cos(a) * r,
          center.dy + math.sin(a) * r,
        );
        canvas.drawCircle(lobe, r * 0.22, metal..strokeWidth = 0.8);
      }
    }
  }

  void _honeycomb(Canvas canvas, Size size) {
    final r = size.shortestSide * 0.055;
    final dx = r * 1.75;
    final dy = r * 1.52;
    final paint = _stroke..strokeWidth = 0.8;
    var row = 0;
    for (var y = -r; y < size.height + r; y += dy, row++) {
      final xOff = row.isOdd ? dx / 2 : 0.0;
      for (var x = -r + xOff; x < size.width + r; x += dx) {
        _hex(canvas, Offset(x, y), r, paint);
      }
    }
  }

  void _hex(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 6 + i * math.pi / 3;
      final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _chevrons(Canvas canvas, Size size) {
    final paint = _stroke..strokeWidth = 1.6;
    // Large Freedom-style arrow occupying the right half.
    final path = Path()
      ..moveTo(size.width * 0.42, size.height * 0.08)
      ..lineTo(size.width * 0.78, size.height * 0.5)
      ..lineTo(size.width * 0.42, size.height * 0.92)
      ..moveTo(size.width * 0.58, size.height * 0.08)
      ..lineTo(size.width * 0.94, size.height * 0.5)
      ..lineTo(size.width * 0.58, size.height * 0.92);
    canvas.drawPath(path, paint);

    paint
      ..strokeWidth = 0.7
      ..color = ink.withValues(alpha: ink.a * 0.45);
    for (var i = 0; i < 6; i++) {
      final x = size.width * (0.06 + i * 0.07);
      canvas.drawLine(
        Offset(x, size.height * 0.18),
        Offset(x + 10, size.height * 0.5),
        paint,
      );
      canvas.drawLine(
        Offset(x + 10, size.height * 0.5),
        Offset(x, size.height * 0.82),
        paint,
      );
    }
  }

  void _waves(Canvas canvas, Size size) {
    for (var i = 0; i < 6; i++) {
      final path = Path();
      final amp = size.height * (0.05 + i * 0.018);
      final y0 = size.height * (0.28 + i * 0.1);
      final phase = i * 0.9;
      path.moveTo(0, y0);
      for (var x = 0.0; x <= size.width; x += 4) {
        final t = x / size.width * math.pi * 2.2 + phase;
        path.lineTo(x, y0 + math.sin(t) * amp);
      }
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 + i * 0.15
        ..color = Color.lerp(
          accent.withValues(alpha: 0.18),
          ink.withValues(alpha: 0.5),
          i / 6,
        )!
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawPath(path, paint);
    }
  }

  void _gem(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.26, size.height * 0.5);
    final w = size.width * 0.38;
    final h = size.height * 0.78;
    final vertices = <Offset>[
      origin.translate(0, -h / 2),
      origin.translate(w * 0.42, -h * 0.22),
      origin.translate(w * 0.38, h * 0.28),
      origin.translate(0, h / 2),
      origin.translate(-w * 0.34, h * 0.18),
      origin.translate(-w * 0.38, -h * 0.18),
    ];
    final fill = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.32),
          accent.withValues(alpha: 0.04),
        ],
      ).createShader(Rect.fromCircle(center: origin, radius: w));
    final path = Path()..addPolygon(vertices, true);
    canvas.drawPath(path, fill);
    final edge = _stroke
      ..strokeWidth = 1.2
      ..color = ink.withValues(alpha: ink.a * 1.2);
    canvas.drawPath(path, edge);
    for (final v in vertices) {
      canvas.drawLine(origin, v, edge..strokeWidth = 0.7);
    }
  }

  void _shards(Canvas canvas, Size size) {
    final rng = math.Random(_stableHash('${ink.r}${ink.g}${ink.b}'));
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (var i = 0; i < 14; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final s = size.shortestSide * (0.08 + rng.nextDouble() * 0.16);
      final path = Path()
        ..moveTo(x, y - s)
        ..lineTo(x + s * (0.4 + rng.nextDouble()), y + s * 0.2)
        ..lineTo(x - s * 0.35, y + s * 0.55)
        ..close();
      paint.color = ink.withValues(alpha: 0.05 + rng.nextDouble() * 0.1);
      canvas.drawPath(path, paint);
    }
  }

  void _mesh(Canvas canvas, Size size) {
    const step = 7.0;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = ink;
    final cx = size.width * 0.5;
    final cy = size.height * 0.45;
    final maxD = math.max(size.width, size.height);
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        final d = (Offset(x, y) - Offset(cx, cy)).distance / maxD;
        final a = (ink.a * (0.55 - d * 0.7)).clamp(0.0, 0.4);
        if (a < 0.03) continue;
        paint.color = ink.withValues(alpha: a);
        canvas.drawCircle(Offset(x, y), 0.9, paint);
      }
    }
  }

  void _diagonal(Canvas canvas, Size size) {
    final band = Path()
      ..moveTo(size.width * 0.62, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.48, size.height)
      ..close();
    final gold = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.85),
          Color.lerp(accent, const Color(0xFF1A1208), 0.35)!,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(band, gold);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.18);
    canvas.drawLine(
      Offset(size.width * 0.62, 0),
      Offset(size.width * 0.48, size.height),
      line,
    );
  }

  @override
  bool shouldRepaint(CardFaceMotifPainter old) =>
      old.motif != motif || old.ink != ink || old.accent != accent;
}
