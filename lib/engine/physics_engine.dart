import 'dart:math' as math;
import 'dart:ui';

import 'constants.dart';
import 'models.dart';
import 'prng.dart';

class EngineCallbacks {
  final void Function(int level)? onDrop;
  final void Function()? onSwap;
