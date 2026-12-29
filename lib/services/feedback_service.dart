import 'package:flutter/services.dart';

import 'storage_service.dart';

class FeedbackService {
  final StorageService _storage;
  bool _muted = false;
  DateTime _lastCollision = DateTime.fromMillisecondsSinceEpoch(0);

  FeedbackService(this._storage) {
    _muted = _storage.getBool('neon_muted', false);
  }

  bool get isMuted => _muted;

