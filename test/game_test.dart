import 'package:flutter_test/flutter_test.dart';
import 'package:neon_shape_merge/engine/constants.dart';
import 'package:neon_shape_merge/engine/models.dart';
import 'package:neon_shape_merge/engine/physics_engine.dart';
import 'package:neon_shape_merge/engine/prng.dart';
import 'package:neon_shape_merge/services/network_service.dart';

void main() {
  test('Xoshiro128 produces deterministic sequence for daily seed', () {
    final a = Xoshiro128()..seed(20261229 ^ 0x51A7F3C1);
