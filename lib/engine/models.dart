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

