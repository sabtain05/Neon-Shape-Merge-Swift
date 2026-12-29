import 'dart:convert';
import 'dart:io';

class StorageService {
  final Map<String, String> _cache = {};
  File? _file;

  Future<void> init([Directory? baseDir]) async {
    try {
      final Directory dir = baseDir ?? Directory.systemTemp;
      final File target = File('${dir.path}/neon_shape_merge_store.json');
      _file = target;
      if (await target.exists()) {
        final String raw = await target.readAsString();
        final dynamic decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is String) {
              _cache[entry.key] = entry.value as String;
            }
          }
        }
      }
    } catch (_) {
      // Fallback to in-memory cache if filesystem is unavailable.
    }
  }

  String? getString(String key) => _cache[key];

  int getInt(String key, [int fallback = 0]) {
    final String? raw = _cache[key];
    return raw == null ? fallback : (int.tryParse(raw) ?? fallback);
  }

  bool getBool(String key, [bool fallback = false]) {
    final String? raw = _cache[key];
    if (raw == null) return fallback;
    return raw == '1' || raw == 'true';
  }

  Future<void> setString(String key, String value) async {
    _cache[key] = value;
    await _flush();
  }

  Future<void> setInt(String key, int value) => setString(key, value.toString());

  Future<void> setBool(String key, bool value) =>
      setString(key, value ? '1' : '0');

  Future<void> remove(String key) async {
    _cache.remove(key);
    await _flush();
  }

  Future<void> _flush() async {
    final File? target = _file;
    if (target == null) return;
    try {
      await target.writeAsString(jsonEncode(_cache), flush: true);
    } catch (_) {
      // Ignore write errors so gameplay is never interrupted.
    }
  }
}
