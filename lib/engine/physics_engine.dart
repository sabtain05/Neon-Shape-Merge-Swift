import 'dart:math' as math;
import 'dart:ui';

import 'constants.dart';
import 'models.dart';
import 'prng.dart';

class EngineCallbacks {
  final void Function(int level)? onDrop;
  final void Function()? onSwap;
  final void Function(double speed, int level)? onCollision;
  final void Function(int level, int combo)? onMerge;
  final void Function()? onSupernova;
  final void Function()? onGameOver;
  final void Function(bool isDaily, int score)? onHighScore;
  final void Function(int tier)? onHighTierMerge;
  final void Function()? onBoardChanged;

  const EngineCallbacks({
    this.onDrop,
    this.onSwap,
    this.onCollision,
    this.onMerge,
    this.onSupernova,
    this.onGameOver,
    this.onHighScore,
    this.onHighTierMerge,
    this.onBoardChanged,
  });
}

class PhysicsEngine {
  GamePhase phase = GamePhase.title;
  bool isDailyMode = false;
  int activeDaySeed = utcDateSeed();
  final Xoshiro128 rng = Xoshiro128();
  final math.Random _vfxRng = math.Random();
  final EngineCallbacks callbacks;

  final List<Orb> orbs = [];
  final List<Particle> particles = [];
  final List<Shockwave> shockwaves = [];
  final List<FloatingText> floatingTexts = [];

  int currentLevel = 0;
  int nextLevel = 0;
  int queuedAfterNext = -1;
  int holdLevel = -1;
  int maxTierReached = 0;

  double hoverX = kBoxWidth * 0.5;
  double dropTimer = 0.0;
  double hitstopTimer = 0.0;
  int score = 0;
  int highScoreClassic = 0;
  int highScoreDaily = 0;
  int combo = 0;
  double comboTimer = 0.0;
  double dangerGlow = 0.0;
  double screenShake = 0.0;
  double elapsedTime = 0.0;
  double _accumulator = 0.0;

  PhysicsEngine({this.callbacks = const EngineCallbacks()}) {
    seedForMode();
    currentLevel = rng.nextInt(0, 4);
    nextLevel = rng.nextInt(0, 4);
  }

  int get activeHighScore => isDailyMode ? highScoreDaily : highScoreClassic;

  set activeHighScore(int value) {
    if (isDailyMode) {
      highScoreDaily = value;
    } else {
      highScoreClassic = value;
    }
  }

  void seedForMode([DateTime? now]) {
    activeDaySeed = utcDateSeed(now);
    if (isDailyMode) {
      rng.seed(activeDaySeed ^ 0x51A7F3C1);
    } else {
      final int ms = (now ?? DateTime.now()).millisecondsSinceEpoch;
      rng.seed((ms & 0xFFFFFFFF) ^ 0x9E3779B9);
    }
  }

  void setAimX(double boxLocalX) {
    final double r = kLevelRadii[currentLevel];
    hoverX = boxLocalX.clamp(r + 5.0, kBoxWidth - r - 5.0);
  }

  void advanceQueue() {
    currentLevel = nextLevel;
    if (queuedAfterNext >= 0) {
      nextLevel = queuedAfterNext;
      queuedAfterNext = -1;
    } else {
      nextLevel = rng.nextInt(0, 4);
    }
    setAimX(hoverX);
  }

  void doHoldSwap() {
    if (phase != GamePhase.playing) return;
    callbacks.onSwap?.call();
    if (holdLevel < 0) {
      holdLevel = currentLevel;
      advanceQueue();
    } else {
      final int retrieved = holdLevel;
      holdLevel = -1;
      queuedAfterNext = nextLevel;
      nextLevel = currentLevel;
      currentLevel = retrieved;
      setAimX(hoverX);
    }
    callbacks.onBoardChanged?.call();
  }

  void reset({DateTime? now}) {
    orbs.clear();
    particles.clear();
    shockwaves.clear();
    floatingTexts.clear();
    score = 0;
    combo = 0;
    comboTimer = 0.0;
    dangerGlow = 0.0;
    dropTimer = 0.15;
    hitstopTimer = 0.0;
    screenShake = 0.0;
    _accumulator = 0.0;
    holdLevel = -1;
    queuedAfterNext = -1;
    maxTierReached = 0;
    phase = GamePhase.playing;
    seedForMode(now);
    currentLevel = rng.nextInt(0, 4);
    nextLevel = rng.nextInt(0, 4);
    hoverX = kBoxWidth * 0.5;
    callbacks.onBoardChanged?.call();
  }

  bool dropCurrentOrb() {
    if (phase != GamePhase.playing || dropTimer > 0.0) return false;
    final double r = kLevelRadii[currentLevel];
    final double clampedX = hoverX.clamp(r + 5.0, kBoxWidth - r - 5.0);
    orbs.add(
      Orb(
        x: clampedX,
        y: kSpawnOffsetY,
        level: currentLevel,
        radius: r,
        mass: r * r,
        angVel: (_vfxRng.nextInt(31) - 15) * 0.05,
        squash: 0.18,
        flash: 0.25,
      ),
    );
    if (currentLevel > maxTierReached) maxTierReached = currentLevel;
    callbacks.onDrop?.call(currentLevel);
    dropTimer = kDropCooldown;
    advanceQueue();
    callbacks.onBoardChanged?.call();
    return true;
  }

  double computeGhostY(double x, double r) {
    double bestY = kBoxHeight - r;
    for (final orb in orbs) {
      if (orb.dead) continue;
      final double dx = x - orb.x;
      final double rSum = r + orb.radius;
      if (dx.abs() < rSum) {
        final double dy = math.sqrt(math.max(0.0, rSum * rSum - dx * dx));
        final double candY = orb.y - dy;
        if (candY < bestY) bestY = candY;
      }
    }
    return bestY.clamp(kSpawnOffsetY, kBoxHeight - r);
  }

  void triggerGameOver() {
    if (phase == GamePhase.gameOver) return;
    phase = GamePhase.gameOver;
    dangerGlow = 1.0;
    screenShake = 14.0;
    callbacks.onGameOver?.call();
    if (score > activeHighScore) {
      activeHighScore = score;
      callbacks.onHighScore?.call(isDailyMode, score);
    } else if (score > 0) {
      callbacks.onHighScore?.call(isDailyMode, score);
    }
  }

  void update(double dt) {
    final double clampedDt = dt.clamp(0.0, 0.1);
    elapsedTime += clampedDt;
    if (phase != GamePhase.playing) return;

    if (screenShake > 0.0) {
      screenShake = math.max(0.0, screenShake - clampedDt * 55.0);
    }
    if (comboTimer > 0.0) {
      comboTimer -= clampedDt;
      if (comboTimer <= 0.0) combo = 0;
    }
    if (dropTimer > 0.0) {
      dropTimer = math.max(0.0, dropTimer - clampedDt);
    }

    if (hitstopTimer > 0.0) {
      hitstopTimer -= clampedDt;
    } else {
      _accumulator += clampedDt;
      while (_accumulator >= kFixedDt) {
        stepPhysics(kFixedDt);
        _accumulator -= kFixedDt;
      }
    }

    double closestDist = 999.0;
    bool hitRedLine = false;
    for (final orb in orbs) {
      if (orb.scaleAnim < 1.0) {
        orb.scaleAnim = math.min(1.0, orb.scaleAnim + clampedDt * 6.5);
      }
      orb.squash = orb.squash > 0.001
          ? orb.squash * math.exp(-12.0 * clampedDt)
          : 0.0;
      orb.flash = orb.flash > 0.001
          ? orb.flash * math.exp(-9.0 * clampedDt)
          : 0.0;

      if (!orb.dead) {
        if (!orb.armed && (orb.y - orb.radius > kDangerOffsetY + 4.0)) {
          orb.armed = true;
        }
        if (orb.armed) {
          final double distToLine = (orb.y - orb.radius) - kDangerOffsetY;
          if (distToLine < closestDist) closestDist = distToLine;
          if (orb.y - orb.radius <= kDangerOffsetY) {
            hitRedLine = true;
          }
        }
      }
    }

    if (hitRedLine) {
      triggerGameOver();
      return;
    }

    final double targetGlow = (1.0 - closestDist / 120.0).clamp(0.0, 1.0);
    dangerGlow = dangerGlow + (targetGlow - dangerGlow) * (clampedDt * 8.0);

    _updateVfx(clampedDt);
  }

  void _updateVfx(double dt) {
    final double drag = math.exp(-2.6 * dt);
    for (final p in particles) {
      p.vx *= drag;
      p.vy *= drag;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
    }
    particles.removeWhere((p) => p.life <= 0.0);

    for (final sw in shockwaves) {
      sw.life -= dt;
      final double prog = 1.0 - (sw.life / sw.maxLife).clamp(0.0, 1.0);
      sw.radius = 14.0 + (sw.maxRadius - 14.0) * (1.0 - math.pow(1.0 - prog, 2.5));
    }
    shockwaves.removeWhere((sw) => sw.life <= 0.0);

    for (final t in floatingTexts) {
      t.y -= 36.0 * dt;
      t.life -= dt;
    }
    floatingTexts.removeWhere((t) => t.life <= 0.0);
  }

  void stepPhysics(double dt) {
    final double sdt = dt / kSubsteps;
    final List<MergeEvent> merges = [];
    double maxImpact = 0.0;
    int maxImpactLvl = 0;

    for (int step = 0; step < kSubsteps; step++) {
      for (final c in orbs) {
        if (c.dead) continue;
        c.vy += kGravity * sdt;
        c.x += c.vx * sdt;
        c.y += c.vy * sdt;
        c.angle += c.angVel * sdt;
        c.angVel *= 0.997;

        if (c.x - c.radius < 0.0) {
          final double imp = c.vx.abs();
          c.x = c.radius;
          c.vx *= -kRestitution;
          c.vy *= kFriction;
          c.angVel -= c.vy / math.max(c.radius * 2.5, 12.0) * 0.2;
          if (imp > 85.0) {
            c.squash = math.min(0.22, imp / 1400.0);
            if (imp > maxImpact) {
              maxImpact = imp;
              maxImpactLvl = c.level;
            }
          }
        } else if (c.x + c.radius > kBoxWidth) {
          final double imp = c.vx.abs();
          c.x = kBoxWidth - c.radius;
          c.vx *= -kRestitution;
          c.vy *= kFriction;
          c.angVel += c.vy / math.max(c.radius * 2.5, 12.0) * 0.2;
          if (imp > 85.0) {
            c.squash = math.min(0.22, imp / 1400.0);
            if (imp > maxImpact) {
              maxImpact = imp;
              maxImpactLvl = c.level;
            }
          }
        }

        if (c.y + c.radius > kBoxHeight) {
          final double imp = c.vy.abs();
          c.y = kBoxHeight - c.radius;
          c.vy *= -kRestitution;
          c.vx *= kFriction;
          c.armed = true;
          final double targetAngVel = c.vx / math.max(c.radius, 12.0);
          c.angVel = c.angVel + (targetAngVel - c.angVel) * 0.15;
          if (imp > 95.0) {
            c.squash = math.min(0.26, imp / 1300.0);
            if (imp > maxImpact) {
              maxImpact = imp;
              maxImpactLvl = c.level;
            }
          }
        }
      }

      for (int i = 0; i < orbs.length; i++) {
        final Orb a = orbs[i];
        if (a.dead) continue;
        for (int j = i + 1; j < orbs.length; j++) {
          final Orb b = orbs[j];
          if (b.dead) continue;

          final double dx = b.x - a.x;
          final double dy = b.y - a.y;
          final double dist2 = dx * dx + dy * dy;
          final double rSum = a.radius + b.radius;

          if (dist2 < rSum * rSum) {
            double dist = math.sqrt(dist2);
            if (dist == 0.0) dist = 0.1;

            a.armed = true;
            b.armed = true;

            if (a.level == b.level) {
              a.dead = true;
              b.dead = true;
              merges.add(
                MergeEvent(
                  x: (a.x + b.x) * 0.5,
                  y: (a.y + b.y) * 0.5,
                  nextLevel: a.level + 1,
                  v1x: a.vx,
                  v1y: a.vy,
                  v2x: b.vx,
                  v2y: b.vy,
                ),
              );
              continue;
            }

            final double nx = dx / dist;
            final double ny = dy / dist;
            final double overlap = rSum - dist;
            final double totalM = a.mass + b.mass;
            final double ratioI = b.mass / totalM;
            final double ratioJ = a.mass / totalM;

            a.x -= nx * overlap * ratioI;
            a.y -= ny * overlap * ratioI;
            b.x += nx * overlap * ratioJ;
            b.y += ny * overlap * ratioJ;

            final double relVx = b.vx - a.vx;
            final double relVy = b.vy - a.vy;
            final double vn = relVx * nx + relVy * ny;

            if (vn < 0.0) {
              final double invM = (1.0 / a.mass) + (1.0 / b.mass);
              final double jImp = -(1.0 + kRestitution) * vn / invM;
              final double impX = nx * jImp;
              final double impY = ny * jImp;

              a.vx -= impX / a.mass;
              a.vy -= impY / a.mass;
              b.vx += impX / b.mass;
              b.vy += impY / b.mass;

              final double tx = -ny;
              final double ty = nx;
              final double vt = relVx * tx + relVy * ty;
              a.angVel += (vt / math.max(a.radius, 12.0)) * 0.08;
              b.angVel -= (vt / math.max(b.radius, 12.0)) * 0.08;

              final double imp = vn.abs();
              if (imp > 85.0) {
                final double sq = math.min(0.22, imp / 1450.0);
                a.squash = math.max(a.squash, sq);
                b.squash = math.max(b.squash, sq);
                if (imp > maxImpact) {
                  maxImpact = imp;
                  maxImpactLvl = math.max(a.level, b.level);
                }
              }
            }
          }
        }
      }
    }

    if (maxImpact > 85.0) {
      callbacks.onCollision?.call(maxImpact, maxImpactLvl);
    }

    orbs.removeWhere((c) => c.dead);

    if (merges.isNotEmpty) {
      for (final m in merges) {
        combo++;
        comboTimer = 1.15;
        final int pts = m.nextLevel * m.nextLevel * 10 * combo;
        score += pts;

        final Color mCol = kLevelColors[math.min(m.nextLevel - 1, 9)];
        _spawnParticles(m.x, m.y, mCol, 18 + m.nextLevel * 3, 1.0 + m.nextLevel * 0.06);
        _spawnShockwave(
          m.x,
          m.y,
          kLevelRadii[math.min(m.nextLevel, 9)] * 2.5 + 40.0,
          mCol,
          0.42 + m.nextLevel * 0.03,
        );
        final String label = '+$pts${combo > 1 ? ' (x$combo)' : ''}';
        floatingTexts.add(
          FloatingText(x: m.x, y: m.y, text: label, color: mCol, life: 1.0, maxLife: 1.0),
        );

        if (m.nextLevel >= 6 || combo >= 3) {
          hitstopTimer = math.max(hitstopTimer, 0.038);
        }
        if (m.nextLevel >= 7) {
          screenShake += (m.nextLevel - 6) * 4.5;
          callbacks.onHighTierMerge?.call(m.nextLevel + 1);
        }

        if (m.nextLevel < 10) {
          if (m.nextLevel > maxTierReached) maxTierReached = m.nextLevel;
          callbacks.onMerge?.call(m.nextLevel, combo);
          final double r = kLevelRadii[m.nextLevel];
          orbs.add(
            Orb(
              x: m.x,
              y: m.y,
              vx: (m.v1x + m.v2x) * 0.5,
              vy: (m.v1y + m.v2y) * 0.5 - 220.0,
              level: m.nextLevel,
              radius: r,
              mass: r * r,
              armed: true,
              scaleAnim: 0.25,
              angVel: (_vfxRng.nextInt(41) - 20) * 0.08,
              squash: 0.28,
              flash: 0.95,
            ),
          );
        } else {
          maxTierReached = 9;
          callbacks.onSupernova?.call();
          hitstopTimer = 0.065;
          screenShake += 22.0;
          score += 10000;
          floatingTexts.add(
            FloatingText(
              x: m.x,
              y: m.y,
              text: 'SUPERNOVA! +10000',
              color: const Color(0xFFFFFFFF),
              life: 1.2,
              maxLife: 1.2,
            ),
          );
          _spawnParticles(m.x, m.y, const Color(0xFFFFFFFF), 64, 1.6);
          _spawnShockwave(m.x, m.y, 380.0, kNeonCyan, 0.75);
        }
      }

      if (score > activeHighScore) {
        activeHighScore = score;
        callbacks.onHighScore?.call(isDailyMode, score);
      }
      callbacks.onBoardChanged?.call();
    }
  }

  void _spawnParticles(double x, double y, Color color, int count, double speedScale) {
    for (int i = 0; i < count; i++) {
      final double ang = _vfxRng.nextDouble() * math.pi * 2.0;
      final double spd = (70.0 + _vfxRng.nextDouble() * 190.0) * speedScale;
      final double life = 0.45 + _vfxRng.nextDouble() * 0.50;
      particles.add(
        Particle(
          x: x,
          y: y,
          vx: math.cos(ang) * spd,
          vy: math.sin(ang) * spd,
          color: color,
          life: life,
          maxLife: life,
          radius: 3.0 + _vfxRng.nextDouble() * 4.0,
        ),
      );
    }
  }

  void _spawnShockwave(double x, double y, double maxR, Color color, double life) {
    shockwaves.add(
      Shockwave(
        x: x,
        y: y,
        radius: 12.0,
        maxRadius: maxR,
        color: color,
        life: life,
        maxLife: life,
      ),
    );
  }

  String serializeBoard() {
    final sb = StringBuffer()
      ..write('$activeDaySeed|$score|$currentLevel|$nextLevel|$holdLevel|')
      ..write('$queuedAfterNext|$maxTierReached|')
      ..write('${rng.state[0]}|${rng.state[1]}|${rng.state[2]}|${rng.state[3]}|')
      ..write('${orbs.length}|');
    for (final c in orbs) {
      if (c.dead) continue;
      sb.write(
        '${c.x.toStringAsFixed(2)},${c.y.toStringAsFixed(2)},'
        '${c.vx.toStringAsFixed(2)},${c.vy.toStringAsFixed(2)},'
        '${c.level},${c.angle.toStringAsFixed(3)},'
        '${c.angVel.toStringAsFixed(3)},${c.armed ? 1 : 0};',
      );
    }
    return sb.toString();
  }

  bool deserializeBoard(String raw) {
    final List<String> parts = raw.split('|');
    if (parts.length < 13) return false;
    final int savedDay = int.tryParse(parts[0]) ?? 0;
    if (isDailyMode && savedDay != activeDaySeed) return false;

    final int savedCount = int.tryParse(parts[11]) ?? 0;
    if (savedCount <= 0 || savedCount > 120) return false;

    final List<Orb> loaded = [];
    for (final entry in parts[12].split(';')) {
      if (entry.isEmpty) continue;
      final List<String> fields = entry.split(',');
      if (fields.length != 8) continue;
      final double? rx = double.tryParse(fields[0]);
      final double? ry = double.tryParse(fields[1]);
      final double? vx = double.tryParse(fields[2]);
      final double? vy = double.tryParse(fields[3]);
      final int? lvl = int.tryParse(fields[4]);
      final double? ang = double.tryParse(fields[5]);
      final double? angV = double.tryParse(fields[6]);
      final int? armedInt = int.tryParse(fields[7]);
      if (rx == null || ry == null || vx == null || vy == null ||
          lvl == null || ang == null || angV == null || armedInt == null) {
        continue;
      }
      if (lvl >= 0 && lvl < 10) {
        final double r = kLevelRadii[lvl];
        loaded.add(
          Orb(
            x: rx,
            y: ry,
            vx: vx,
            vy: vy,
            level: lvl,
            radius: r,
            mass: r * r,
            armed: armedInt != 0,
            scaleAnim: 1.0,
            angle: ang,
            angVel: angV,
          ),
        );
      }
    }
    if (loaded.isEmpty) return false;

    orbs
      ..clear()
      ..addAll(loaded);
    score = math.max(0, int.tryParse(parts[1]) ?? 0);
    currentLevel = (int.tryParse(parts[2]) ?? 0).clamp(0, 4);
    nextLevel = (int.tryParse(parts[3]) ?? 0).clamp(0, 4);
    final int h = int.tryParse(parts[4]) ?? -1;
    holdLevel = (h < -1 || h > 4) ? -1 : h;
    final int q = int.tryParse(parts[5]) ?? -1;
    queuedAfterNext = (q < -1 || q > 4) ? -1 : q;
    maxTierReached = (int.tryParse(parts[6]) ?? 0).clamp(0, 9);
    for (int i = 0; i < 4; i++) {
      rng.state[i] = (int.tryParse(parts[7 + i]) ?? 0) & 0xFFFFFFFF;
    }
    phase = GamePhase.playing;
    return true;
  }
}
