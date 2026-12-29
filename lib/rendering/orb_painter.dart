import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../engine/constants.dart';

void drawNeonOrb(
  Canvas canvas, {
  required Offset center,
  required double radius,
  required int level,
  double scale = 1.0,
  double angle = 0.0,
  double squash = 0.0,
  double flash = 0.0,
  double alpha = 1.0,
}) {
  final double sr = radius * scale;
  if (sr < 1.0 || alpha <= 0.01) return;

  final Color baseCol = kLevelColors[level.clamp(0, 9)];
  final double sqX = 1.0 + squash;
  final double sqY = 1.0 - squash * 0.75;

  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(sqX, sqY);

  final Paint haloPaint = Paint()
    ..color = baseCol.withValues(alpha: (0.38 * alpha).clamp(0.0, 1.0))
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, sr * 0.42);
  canvas.drawCircle(Offset.zero, sr * 1.08, haloPaint);

  final Rect rect = Rect.fromCircle(center: Offset.zero, radius: sr);
  final Color coreDark = Color.lerp(
    const Color(0xFF0A0F21),
    baseCol,
    0.26,
  )!;
  final Paint bodyPaint = Paint()
    ..shader = RadialGradient(
      colors: [
        coreDark.withValues(alpha: alpha),
        baseCol.withValues(alpha: (0.48 * alpha).clamp(0.0, 1.0)),
        baseCol.withValues(alpha: (0.94 * alpha).clamp(0.0, 1.0)),
      ],
      stops: const [0.0, 0.72, 1.0],
    ).createShader(rect);
  canvas.drawCircle(Offset.zero, sr, bodyPaint);

  final Offset specPos = Offset(-sr * 0.30, -sr * 0.32);
  final Paint specPaint = Paint()
    ..shader = RadialGradient(
      colors: [
        const Color(0xFFFFFFFF).withValues(alpha: (0.58 * alpha).clamp(0.0, 1.0)),
        const Color(0xFFFFFFFF).withValues(alpha: 0.0),
      ],
    ).createShader(Rect.fromCircle(center: specPos, radius: sr * 0.38));
  canvas.drawCircle(specPos, sr * 0.38, specPaint);

  canvas.save();
  canvas.rotate(angle);
  _drawTierGlyph(canvas, sr, level, baseCol, alpha);
  canvas.restore();

  final Color rimCol = Color.lerp(baseCol, const Color(0xFFFFFFFF), 0.65)!;
  final Paint rimPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.4, sr * 0.075)
    ..color = rimCol.withValues(alpha: alpha);
  canvas.drawCircle(Offset.zero, sr - rimPaint.strokeWidth * 0.4, rimPaint);

  if (flash > 0.01) {
    final Paint flashPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
          .withValues(alpha: (flash.clamp(0.0, 1.0) * alpha));
    canvas.drawCircle(Offset.zero, sr, flashPaint);
  }

  canvas.restore();
}

void _drawTierGlyph(
  Canvas canvas,
  double r,
  int level,
  Color baseCol,
  double alpha,
) {
  final Color glyphCol = Color.lerp(baseCol, const Color(0xFFFFFFFF), 0.72)!
      .withValues(alpha: (0.92 * alpha).clamp(0.0, 1.0));
  final double sw = math.max(1.2, r * 0.085);
  final Paint stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = sw
    ..strokeJoin = StrokeJoin.round
    ..color = glyphCol;
  final Paint fill = Paint()
    ..style = PaintingStyle.fill
    ..color = glyphCol;

  switch (level) {
    case 0:
      canvas.drawCircle(Offset.zero, r * 0.24, stroke);
    case 1:
      canvas.drawCircle(Offset(-r * 0.25, 0), r * 0.12, fill);
      canvas.drawCircle(Offset(r * 0.25, 0), r * 0.12, fill);
    case 2:
      _drawPolygon(canvas, r * 0.38, 3, stroke);
    case 3:
      _drawPolygon(canvas, r * 0.40, 4, stroke);
    case 4:
      _drawPolygon(canvas, r * 0.42, 5, stroke);
    case 5:
      _drawPolygon(canvas, r * 0.44, 6, stroke);
    case 6:
      _drawStar(canvas, r * 0.48, r * 0.24, 4, stroke);
    case 7:
      _drawStar(canvas, r * 0.48, r * 0.25, 6, stroke);
      canvas.drawCircle(Offset.zero, r * 0.58, stroke..strokeWidth = sw * 0.7);
    case 8:
      _drawPolygon(canvas, r * 0.50, 8, stroke);
      _drawPolygon(canvas, r * 0.26, 4, stroke);
    default:
      _drawStar(canvas, r * 0.54, r * 0.28, 8, stroke);
      canvas.drawCircle(Offset.zero, r * 0.18, fill);
  }
}

void _drawPolygon(Canvas canvas, double radius, int sides, Paint paint) {
  final Path path = Path();
  for (int i = 0; i < sides; i++) {
    final double a = (i * 2.0 * math.pi / sides) - math.pi * 0.5;
    final double px = math.cos(a) * radius;
    final double py = math.sin(a) * radius;
    if (i == 0) {
      path.moveTo(px, py);
    } else {
      path.lineTo(px, py);
    }
  }
  path.close();
  canvas.drawPath(path, paint);
}

void _drawStar(
  Canvas canvas,
  double outerR,
  double innerR,
  int points,
  Paint paint,
) {
  final Path path = Path();
  final int total = points * 2;
  for (int i = 0; i < total; i++) {
    final double r = i.isEven ? outerR : innerR;
    final double a = (i * math.pi / points) - math.pi * 0.5;
    final double px = math.cos(a) * r;
    final double py = math.sin(a) * r;
    if (i == 0) {
      path.moveTo(px, py);
    } else {
      path.lineTo(px, py);
    }
  }
  path.close();
  canvas.drawPath(path, paint);
}
