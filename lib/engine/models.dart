import 'dart:ui';

enum GamePhase { title, playing, gameOver }

class Orb {
  double x;
  double y;
  double vx;
  double vy;
  int level;
  double radius;
  double mass;
  bool dead;
  bool armed;
  double scaleAnim;
  double angle;
  double angVel;
  double squash;
  double flash;

  Orb({
    required this.x,
    required this.y,
    this.vx = 0.0,
    this.vy = 0.0,
    required this.level,
    required this.radius,
    required this.mass,
    this.dead = false,
    this.armed = false,
    this.scaleAnim = 0.0,
    this.angle = 0.0,
    this.angVel = 0.0,
    this.squash = 0.0,
    this.flash = 0.0,
  });
}

class Particle {
  double x;
  double y;
  double vx;
  double vy;
  Color color;
  double life;
  double maxLife;
  double radius;

  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.life,
    required this.maxLife,
    required this.radius,
  });
}

class Shockwave {
  double x;
  double y;
  double radius;
  double maxRadius;
  Color color;
  double life;
  double maxLife;

  Shockwave({
    required this.x,
    required this.y,
    required this.radius,
    required this.maxRadius,
    required this.color,
    required this.life,
    required this.maxLife,
  });
}

class FloatingText {
  double x;
  double y;
  String text;
  Color color;
  double life;
  double maxLife;

  FloatingText({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    required this.life,
    required this.maxLife,
  });
}

class MergeEvent {
  final double x;
  final double y;
  final int nextLevel;
  final double v1x;
  final double v1y;
  final double v2x;
  final double v2y;

  const MergeEvent({
    required this.x,
    required this.y,
    required this.nextLevel,
    required this.v1x,
    required this.v1y,
    required this.v2x,
    required this.v2y,
  });
}

class LeaderboardEntry {
  final String id;
  final String name;
  final int score;

  const LeaderboardEntry({
    required this.id,
    required this.name,
    required this.score,
  });
}
