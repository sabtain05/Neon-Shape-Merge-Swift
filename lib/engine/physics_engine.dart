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
