import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/constants.dart';
import '../engine/models.dart';
import '../engine/physics_engine.dart';
import 'orb_painter.dart';

class GameCanvasPainter extends CustomPainter {
  final PhysicsEngine engine;
  final math.Random _shakeRng = math.Random();

  GameCanvasPainter({required this.engine});

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / kBoxWidth;
    final double scaleY = size.height / kBoxHeight;
    final double scale = math.min(scaleX, scaleY);
    final double offsetX = (size.width - kBoxWidth * scale) * 0.5;
    final double offsetY = (size.height - kBoxHeight * scale) * 0.5;

    double shakeX = 0.0;
    double shakeY = 0.0;
    if (engine.screenShake > 0.01) {
      shakeX = (_shakeRng.nextDouble() * 2.0 - 1.0) * engine.screenShake;
      shakeY = (_shakeRng.nextDouble() * 2.0 - 1.0) * engine.screenShake;
    }

    canvas.save();
    canvas.translate(offsetX + shakeX * scale, offsetY + shakeY * scale);
    canvas.scale(scale, scale);

    final RRect boxRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, kBoxWidth, kBoxHeight),
      const Radius.circular(14),
    );
    canvas.save();
    canvas.clipRRect(boxRRect);

    _drawReactiveCyberGrid(canvas);
    _drawDangerLine(canvas);
    _drawGhostAim(canvas);

    for (final orb in engine.orbs) {
      drawNeonOrb(
        canvas,
        center: Offset(orb.x, orb.y),
        radius: orb.radius,
        level: orb.level,
        scale: orb.scaleAnim,
        angle: orb.angle,
        squash: orb.squash,
        flash: orb.flash,
      );
    }

    if (engine.phase == GamePhase.playing && engine.dropTimer <= 0.0) {
      drawNeonOrb(
        canvas,
        center: Offset(engine.hoverX, kSpawnOffsetY),
        radius: kLevelRadii[engine.currentLevel],
        level: engine.currentLevel,
        angle: engine.elapsedTime * 0.8,
        flash: 0.08,
      );
    }

    _drawShockwaves(canvas);
    _drawParticles(canvas);
    _drawFloatingTexts(canvas);

    canvas.restore();

    final Color borderCol = engine.isDailyMode ? kNeonGold : kNeonCyan;
    final Paint borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = borderCol.withValues(alpha: 0.65);
    canvas.drawRRect(boxRRect, borderPaint);

    canvas.restore();
  }

  void _drawReactiveCyberGrid(Canvas canvas) {
    final Rect full = const Rect.fromLTWH(0, 0, kBoxWidth, kBoxHeight);
    final Paint bgPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFF0A1024), Color(0xFF050814)],
        radius: 0.95,
      ).createShader(full);
    canvas.drawRect(full, bgPaint);

    const int cols = 12;
    const int rows = 15;
    const double cellW = kBoxWidth / cols;
    const double cellH = kBoxHeight / rows;

    final Paint gridPaint = Paint()
      ..color = kNeonCyan.withValues(alpha: 0.08)
      ..strokeWidth = 1.2;

    for (int i = 1; i < cols; i++) {
      final double x = i * cellW;
      canvas.drawLine(Offset(x, 0), Offset(x, kBoxHeight), gridPaint);
    }
    for (int j = 1; j < rows; j++) {
      final double y = j * cellH;
      canvas.drawLine(Offset(0, y), Offset(kBoxWidth, y), gridPaint);
    }

    final int waveCount = math.min(4, engine.shockwaves.length);
    for (int i = 0; i < waveCount; i++) {
      final Shockwave sw = engine.shockwaves[engine.shockwaves.length - 1 - i];
      final double a = (sw.life / sw.maxLife).clamp(0.0, 1.0);
      final Paint waveGlow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16.0 * a
        ..color = kNeonCyan.withValues(alpha: 0.16 * a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
      canvas.drawCircle(Offset(sw.x, sw.y), sw.radius, waveGlow);
    }

    if (engine.dangerGlow > 0.01) {
      final double pulse =
          0.35 + 0.25 * math.sin(engine.elapsedTime * 10.0);
      final Paint dangerPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            kDangerRed.withValues(
              alpha: (engine.dangerGlow * pulse).clamp(0.0, 0.7),
            ),
            kDangerRed.withValues(alpha: 0.0),
          ],
        ).createShader(const Rect.fromLTWH(0, 0, kBoxWidth, kBoxHeight * 0.24));
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, kBoxWidth, kBoxHeight * 0.24),
        dangerPaint,
      );
    }
  }

  void _drawDangerLine(Canvas canvas) {
    final double alpha = 0.5 +
        0.45 * math.sin(engine.elapsedTime * (4.0 + engine.dangerGlow * 10.0));
    final Paint linePaint = Paint()
      ..color = kDangerRed.withValues(alpha: alpha.clamp(0.0, 1.0))
      ..strokeWidth = 2.5 + engine.dangerGlow * 1.5
      ..strokeCap = StrokeCap.round;
    for (double x = 0.0; x < kBoxWidth; x += 22.0) {
      final double endX = math.min(x + 12.0, kBoxWidth);
      canvas.drawLine(
        Offset(x, kDangerOffsetY),
        Offset(endX, kDangerOffsetY),
        linePaint,
      );
    }
  }

  void _drawGhostAim(Canvas canvas) {
    if (engine.phase != GamePhase.playing || engine.dropTimer > 0.0) return;
    final double r = kLevelRadii[engine.currentLevel];
    final double ghostY = engine.computeGhostY(engine.hoverX, r);
    final Color curCol = kLevelColors[engine.currentLevel];

    final Paint dashPaint = Paint()
      ..color = curCol.withValues(alpha: 0.38)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    for (double y = kSpawnOffsetY + r; y < ghostY - r; y += 18.0) {
      final double segEnd = math.min(y + 9.0, ghostY - r);
      canvas.drawLine(
        Offset(engine.hoverX, y),
        Offset(engine.hoverX, segEnd),
        dashPaint,
      );
    }

    final Paint ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = curCol.withValues(alpha: 0.34);
    canvas.drawCircle(Offset(engine.hoverX, ghostY), r, ringPaint);
  }

  void _drawShockwaves(Canvas canvas) {
    for (final sw in engine.shockwaves) {
      final double a = (sw.life / sw.maxLife).clamp(0.0, 1.0);
      final Paint paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, 5.0 * a)
        ..blendMode = BlendMode.plus
        ..color = sw.color.withValues(alpha: (a * 0.78).clamp(0.0, 1.0));
      canvas.drawCircle(Offset(sw.x, sw.y), sw.radius, paint);
    }
  }

  void _drawParticles(Canvas canvas) {
    for (final p in engine.particles) {
      final double a = (p.life / p.maxLife).clamp(0.0, 1.0);
      final Offset pos = Offset(p.x, p.y);
      final Offset tail = Offset(p.x - p.vx * 0.025, p.y - p.vy * 0.025);
      final Paint trailPaint = Paint()
        ..color = p.color.withValues(alpha: (a * 0.6).clamp(0.0, 1.0))
        ..strokeWidth = math.max(1.0, p.radius * a * 0.9)
        ..blendMode = BlendMode.plus
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pos, tail, trailPaint);

      final Paint corePaint = Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: (a * 0.72).clamp(0.0, 1.0))
        ..blendMode = BlendMode.plus;
      canvas.drawCircle(pos, p.radius * a, corePaint);

      final Paint glowPaint = Paint()
        ..color = p.color.withValues(alpha: (a * 0.55).clamp(0.0, 1.0))
        ..blendMode = BlendMode.plus;
      canvas.drawCircle(pos, p.radius * a * 1.4, glowPaint);
    }
  }

  void _drawFloatingTexts(Canvas canvas) {
    for (final t in engine.floatingTexts) {
      final double a = (t.life / t.maxLife).clamp(0.0, 1.0);
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: t.text,
          style: TextStyle(
            color: t.color.withValues(alpha: a),
            fontSize: 22,
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(
                color: t.color.withValues(alpha: a * 0.65),
                blurRadius: 10,
              ),
            ],
          ),
        ),
      )
        ..textDirection = TextDirection.ltr
        ..layout();
      tp.paint(canvas, Offset(t.x - tp.width * 0.5, t.y - tp.height * 0.5));
    }
  }

  @override
  bool shouldRepaint(covariant GameCanvasPainter oldDelegate) => true;
}

class MiniOrbWidget extends StatelessWidget {
  final int level;
  final double radius;
  final double alpha;
  final double angle;

  const MiniOrbWidget({
    super.key,
    required this.level,
    required this.radius,
    this.alpha = 1.0,
    this.angle = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final double dim = radius * 2.6;
    return CustomPaint(
      size: Size(dim, dim),
      painter: _MiniOrbPainter(
        level: level,
        radius: radius,
        alpha: alpha,
        angle: angle,
      ),
    );
  }
}

class _MiniOrbPainter extends CustomPainter {
  final int level;
  final double radius;
  final double alpha;
  final double angle;

  const _MiniOrbPainter({
    required this.level,
    required this.radius,
    required this.alpha,
    required this.angle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    drawNeonOrb(
      canvas,
      center: Offset(size.width * 0.5, size.height * 0.5),
      radius: radius,
      level: level,
      angle: angle,
      alpha: alpha,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniOrbPainter oldDelegate) =>
      oldDelegate.level != level ||
      oldDelegate.alpha != alpha ||
      oldDelegate.angle != angle;
}
