import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../engine/constants.dart';
import '../engine/models.dart';
import '../engine/prng.dart';
import 'storage_service.dart';

class RivalInfo {
  final String? name;
  final int pointsNeeded;
  final bool isRankOne;

  const RivalInfo({
    this.name,
    this.pointsNeeded = 0,
    this.isRankOne = false,
  });
}

class NetworkService {
  final StorageService _storage;
  final math.Random _rand = math.Random();
  final void Function()? onUpdate;

  String playerId = '';
  String username = '';
  int totalPlayers = 0;
