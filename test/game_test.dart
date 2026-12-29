import 'package:flutter_test/flutter_test.dart';
import 'package:neon_shape_merge/engine/constants.dart';
import 'package:neon_shape_merge/engine/models.dart';
import 'package:neon_shape_merge/engine/physics_engine.dart';
import 'package:neon_shape_merge/engine/prng.dart';
import 'package:neon_shape_merge/services/network_service.dart';

void main() {
  test('Xoshiro128 produces deterministic sequence for daily seed', () {
    final a = Xoshiro128()..seed(20261229 ^ 0x51A7F3C1);
    final b = Xoshiro128()..seed(20261229 ^ 0x51A7F3C1);
    for (int i = 0; i < 20; i++) {
      expect(a.nextInt(0, 4), equals(b.nextInt(0, 4)));
    }
  });

  test('PhysicsEngine merges two identical orbs and awards combo points', () {
    final engine = PhysicsEngine();
    engine.reset();
    engine.orbs.addAll([
      Orb(
        x: 300,
        y: 600,
        level: 0,
        radius: kLevelRadii[0],
        mass: kLevelRadii[0] * kLevelRadii[0],
        armed: true,
        scaleAnim: 1.0,
      ),
      Orb(
        x: 310,
        y: 600,
        level: 0,
        radius: kLevelRadii[0],
        mass: kLevelRadii[0] * kLevelRadii[0],
        armed: true,
        scaleAnim: 1.0,
      ),
    ]);

    engine.stepPhysics(kFixedDt);
    expect(engine.orbs.length, equals(1));
    expect(engine.orbs.first.level, equals(1));
    expect(engine.score, equals(10));
    expect(engine.combo, equals(1));
  });

  test('PhysicsEngine triggers Supernova when two Tier 9 orbs merge', () {
    bool supernovaHit = false;
    final engine = PhysicsEngine(
      callbacks: EngineCallbacks(onSupernova: () => supernovaHit = true),
    );
    engine.reset();
    final double r = kLevelRadii[9];
    engine.orbs.addAll([
      Orb(x: 280, y: 500, level: 9, radius: r, mass: r * r, armed: true),
      Orb(x: 320, y: 500, level: 9, radius: r, mass: r * r, armed: true),
    ]);

    engine.stepPhysics(kFixedDt);
    expect(supernovaHit, isTrue);
    expect(engine.orbs, isEmpty);
    expect(engine.score, equals(11000));
  });

  test('Hold swap stores and retrieves orbs with queue preservation', () {
    final engine = PhysicsEngine();
    engine.reset();
    engine.currentLevel = 2;
    engine.nextLevel = 4;

    engine.doHoldSwap();
    expect(engine.holdLevel, equals(2));
    expect(engine.currentLevel, equals(4));

    final int third = engine.nextLevel;
    engine.doHoldSwap();
    expect(engine.holdLevel, equals(-1));
    expect(engine.currentLevel, equals(2));
    expect(engine.nextLevel, equals(4));
    expect(engine.queuedAfterNext, equals(third));
  });

  test('Board serialization round-trips cleanly', () {
    final engine = PhysicsEngine();
    engine.reset();
    engine.score = 1240;
    engine.holdLevel = 3;
    engine.orbs.add(
      Orb(
        x: 220,
        y: 540,
        vx: 12,
        vy: -40,
        level: 2,
        radius: kLevelRadii[2],
        mass: kLevelRadii[2] * kLevelRadii[2],
        armed: true,
        scaleAnim: 1.0,
      ),
    );
    final String raw = engine.serializeBoard();

    final restored = PhysicsEngine();
    expect(restored.deserializeBoard(raw), isTrue);
    expect(restored.score, equals(1240));
    expect(restored.holdLevel, equals(3));
    expect(restored.orbs.length, equals(1));
    expect(restored.orbs.first.level, equals(2));
  });

  test('NetworkService parses and sorts leaderboard entries', () {
    final entries = NetworkService.parseBoardData({
      'a': {'name': 'PlayerA', 'score': 1200},
      'b': {'name': 'Sabtain05', 'score': 18420},
      'c': {'name': 'Invalid', 'score': 9999999},
    });
    expect(entries.length, equals(2));
    expect(entries.first.name, equals('Sabtain05'));
    expect(entries.first.score, equals(18420));
  });
}
