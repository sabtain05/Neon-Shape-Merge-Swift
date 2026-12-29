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

  Future<bool> toggleMute() async {
    _muted = !_muted;
    await _storage.setBool('neon_muted', _muted);
    return _muted;
  }

  void playDrop(int level) {
    if (_muted) return;
    HapticFeedback.selectionClick();
    SystemSound.play(SystemSoundType.click);
  }

  void playSwap() {
    if (_muted) return;
    HapticFeedback.selectionClick();
  }

  void playCollision(double speed, int level) {
    if (_muted || speed < 110.0) return;
    final DateTime now = DateTime.now();
    if (now.difference(_lastCollision).inMilliseconds < 65) return;
    _lastCollision = now;
    if (speed > 420.0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void playMerge(int level, int combo) {
    if (_muted) return;
    if (level >= 5 || combo >= 3) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
    SystemSound.play(SystemSoundType.click);
  }

  void playSupernova() {
    if (_muted) return;
    HapticFeedback.vibrate();
    SystemSound.play(SystemSoundType.alert);
  }

  void playGameOver() {
    if (_muted) return;
    HapticFeedback.heavyImpact();
  }
}
