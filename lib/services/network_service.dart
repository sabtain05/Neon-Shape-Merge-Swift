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
  List<LeaderboardEntry> classicBoard = const [];
  List<LeaderboardEntry> dailyBoard = const [];
  List<String> ticker = const [];

  int _bestSubmittedClassic = 0;
  int _bestSubmittedDaily = 0;
  DateTime _lastSubmit = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastTicker = DateTime.fromMillisecondsSinceEpoch(0);
  String _lastTickerMsg = '';
  Timer? _pollTimer;

  NetworkService(this._storage, {this.onUpdate});

  void startPolling() {
    _pollTimer?.cancel();
    unawaited(fetchNetworkData());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(fetchNetworkData()),
    );
  }

  void dispose() {
    _pollTimer?.cancel();
  }

  String sanitizeName(String raw) {
    final String cleaned = raw
        .replaceAll(RegExp(r'[^a-zA-Z0-9 _-]'), '')
        .trim();
    if (cleaned.isNotEmpty) {
      return cleaned.length > 15 ? cleaned.substring(0, 15) : cleaned;
    }
    return 'Guest_${100 + _rand.nextInt(900)}';
  }

  Future<String> getOrCreatePlayerId() async {
    final String? saved = _storage.getString('neon_player_id');
    if (saved != null && RegExp(r'^[a-zA-Z0-9_-]{6,32}$').hasMatch(saved)) {
      return saved;
    }
    final String ts = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final String salt = _rand.nextInt(1 << 30).toRadixString(36);
    final String generated = 'p_${ts}_$salt';
    await _storage.setString('neon_player_id', generated);
    return generated;
  }

  Future<bool> initProfile() async {
    playerId = await getOrCreatePlayerId();
    final String savedName = (_storage.getString('neon_username') ?? '').trim();
    if (savedName.isNotEmpty) {
      await registerProfile(savedName);
      return true;
    }
    return false;
  }

  Future<void> registerProfile(String rawName) async {
    playerId = await getOrCreatePlayerId();
    username = sanitizeName(rawName);
    await _storage.setString('neon_username', username);
    onUpdate?.call();

    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    await _requestJson(
      'PUT',
      '$kFirebaseDbUrl/players/$playerId.json',
      {'name': username, 'time': nowMs},
    );
    await Future.wait([
      _syncLeaderboardName('/leaderboard_classic/$playerId.json'),
      _syncLeaderboardName('/leaderboard_daily/${utcDateSeed()}/$playerId.json'),
    ]);
    await fetchNetworkData();
  }

  Future<void> _syncLeaderboardName(String path) async {
    final dynamic existing = await _requestJson('GET', '$kFirebaseDbUrl$path');
    if (existing is Map<String, dynamic> && existing['score'] is num) {
      await _requestJson('PUT', '$kFirebaseDbUrl$path', {
        'name': username,
        'score': (existing['score'] as num).toInt(),
        'time': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  Future<void> fetchNetworkData() async {
    final String dayKey = utcDateSeed().toString();
    final List<dynamic> results = await Future.wait([
      _requestJson('GET', '$kFirebaseDbUrl/players.json?shallow=true'),
      _requestJson(
        'GET',
        '$kFirebaseDbUrl/leaderboard_classic.json?orderBy=%22score%22&limitToLast=10',
      ),
      _requestJson(
        'GET',
        '$kFirebaseDbUrl/leaderboard_daily/$dayKey.json?orderBy=%22score%22&limitToLast=10',
      ),
      _requestJson(
        'GET',
        '$kFirebaseDbUrl/ticker.json?orderBy=%22time%22&limitToLast=5',
      ),
    ]);

    if (results[0] is Map<String, dynamic>) {
      totalPlayers = (results[0] as Map<String, dynamic>).length;
    }
    if (results[1] is Map<String, dynamic> &&
        !(results[1] as Map<String, dynamic>).containsKey('error')) {
      classicBoard = parseBoardData(results[1] as Map<String, dynamic>);
    }
    if (results[2] is Map<String, dynamic> &&
        !(results[2] as Map<String, dynamic>).containsKey('error')) {
      dailyBoard = parseBoardData(results[2] as Map<String, dynamic>);
    }
    if (results[3] is Map<String, dynamic> &&
        !(results[3] as Map<String, dynamic>).containsKey('error')) {
      ticker = parseTickerData(results[3] as Map<String, dynamic>);
    }
    onUpdate?.call();
  }

  Future<void> submitScore(bool isDaily, int score) async {
    if (playerId.isEmpty || username.isEmpty || score <= 0 || score > 500000) {
      return;
    }
    final int best = isDaily ? _bestSubmittedDaily : _bestSubmittedClassic;
    if (score <= best) return;

    final DateTime now = DateTime.now();
    if (now.difference(_lastSubmit).inMilliseconds < 3000) return;
    _lastSubmit = now;

    final String path = isDaily
        ? '/leaderboard_daily/${utcDateSeed()}/$playerId.json'
        : '/leaderboard_classic/$playerId.json';

    final dynamic res = await _requestJson('PUT', '$kFirebaseDbUrl$path', {
      'name': username,
      'score': score,
      'time': now.millisecondsSinceEpoch,
    });
    if (res != null) {
      if (isDaily) {
        _bestSubmittedDaily = math.max(_bestSubmittedDaily, score);
      } else {
        _bestSubmittedClassic = math.max(_bestSubmittedClassic, score);
      }
      await fetchNetworkData();
    }
  }

  Future<void> pushMergeTicker(int tier) async {
    if (username.isEmpty) return;
    final DateTime now = DateTime.now();
    final String msg = tier >= 10
        ? '$username hit SUPERNOVA!'
        : '$username forged Tier $tier!';
    final int diffMs = now.difference(_lastTicker).inMilliseconds;
    if (diffMs < 5000 || (msg == _lastTickerMsg && diffMs < 30000)) return;
    _lastTicker = now;
    _lastTickerMsg = msg;

    final String clipped = msg.length > 44 ? msg.substring(0, 44) : msg;
    await _requestJson('POST', '$kFirebaseDbUrl/ticker.json', {
      'text': clipped,
      'time': now.millisecondsSinceEpoch,
    });
    await fetchNetworkData();
  }

  RivalInfo computeNextRival(bool isDaily, int currentScore) {
    final List<LeaderboardEntry> board = isDaily ? dailyBoard : classicBoard;
    for (int i = board.length - 1; i >= 0; i--) {
      final entry = board[i];
      if (entry.id != playerId && entry.score > currentScore) {
        return RivalInfo(
          name: entry.name,
          pointsNeeded: entry.score - currentScore,
        );
      }
    }
    if (currentScore > 0 && board.isNotEmpty) {
      return const RivalInfo(isRankOne: true);
    }
    return const RivalInfo();
  }

  static List<LeaderboardEntry> parseBoardData(Map<String, dynamic> data) {
    final List<LeaderboardEntry> entries = [];
    for (final entry in data.entries) {
      final dynamic v = entry.value;
      if (v is! Map<String, dynamic>) continue;
      final String rawName = (v['name'] ?? 'Anon').toString();
      final String name =
          rawName.length > 15 ? rawName.substring(0, 15) : rawName;
      final int sc = (v['score'] is num) ? (v['score'] as num).toInt() : 0;
      if (sc > 0 && sc <= 500000) {
        entries.add(LeaderboardEntry(id: entry.key, name: name, score: sc));
      }
    }
    entries.sort((a, b) => b.score.compareTo(a.score));
    return entries.take(10).toList(growable: false);
  }

  static List<String> parseTickerData(Map<String, dynamic> data) {
    final List<MapEntry<int, String>> items = [];
    for (final v in data.values) {
      if (v is! Map<String, dynamic>) continue;
      final String raw = (v['text'] ?? '').toString();
      final String text = raw.length > 44 ? raw.substring(0, 44) : raw;
      final int time = (v['time'] is num) ? (v['time'] as num).toInt() : 0;
      if (text.isNotEmpty) {
        items.add(MapEntry(time, text));
      }
    }
    items.sort((a, b) => b.key.compareTo(a.key));
    return items.take(5).map((e) => e.value).toList(growable: false);
  }

  Future<dynamic> _requestJson(
    String method,
    String url, [
    Map<String, dynamic>? body,
  ]) async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final Uri uri = Uri.parse(url);
      final HttpClientRequest req = await client
          .openUrl(method, uri)
          .timeout(const Duration(seconds: 8));
      req.headers.contentType = ContentType.json;
      if (body != null) {
        req.write(jsonEncode(body));
      }
      final HttpClientResponse res =
          await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final String text = await res.transform(utf8.decoder).join();
      if (text.isEmpty || text == 'null') return null;
      return jsonDecode(text);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
