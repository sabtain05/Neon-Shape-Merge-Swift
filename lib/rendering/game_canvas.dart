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
