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
