import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'engine/constants.dart';
import 'engine/models.dart';
import 'engine/physics_engine.dart';
import 'engine/prng.dart';
import 'rendering/game_canvas.dart';
import 'services/feedback_service.dart';
import 'services/network_service.dart';
import 'services/storage_service.dart';
import 'ui/hud_widgets.dart';
import 'ui/name_modal.dart';
import 'ui/network_panel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: kPanelBg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const NeonShapeMergeApp());
}

class NeonShapeMergeApp extends StatelessWidget {
  const NeonShapeMergeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neon Shape-Merge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: kBgColor,
        colorScheme: const ColorScheme.dark(
          primary: kNeonCyan,
          secondary: kNeonGold,
          surface: kPanelBg,
        ),
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final StorageService _storage = StorageService();
  late final FeedbackService _feedback;
  late final NetworkService _network;
  late final PhysicsEngine _engine;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _feedback = FeedbackService(_storage);
    _network = NetworkService(
      _storage,
      onUpdate: () {
        if (mounted) setState(() {});
      },
    );
    _engine = PhysicsEngine(
      callbacks: EngineCallbacks(
        onDrop: _feedback.playDrop,
        onSwap: _feedback.playSwap,
        onCollision: _feedback.playCollision,
        onMerge: _feedback.playMerge,
        onSupernova: _feedback.playSupernova,
        onGameOver: _handleGameOver,
        onHighScore: _handleHighScore,
        onHighTierMerge: (tier) => unawaited(_network.pushMergeTicker(tier)),
        onBoardChanged: _saveBoardState,
      ),
    );
    _ticker = createTicker(_onTick)..start();
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    await _storage.init();
    _loadScores();
    _loadBoardState();
    final bool hasName = await _network.initProfile();
    _network.startPolling();
    if (!mounted) return;
    setState(() => _ready = true);
    if (!hasName && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_openNameModal(isEdit: false));
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _network.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final double dt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    _engine.update(dt);
    if (mounted) setState(() {});
  }

  String _boardKey(bool daily) =>
      daily ? 'neon_board_daily' : 'neon_board_classic';

  void _loadScores() {
    _engine.highScoreClassic = _storage.getInt('neon_high_classic', 0);
    final String dailyKey = 'neon_high_daily_${utcDateSeed()}';
    _engine.highScoreDaily = _storage.getInt(dailyKey, 0);
  }

  void _saveScores() {
    unawaited(_storage.setInt('neon_high_classic', _engine.highScoreClassic));
    final String dailyKey = 'neon_high_daily_${_engine.activeDaySeed}';
    unawaited(_storage.setInt(dailyKey, _engine.highScoreDaily));
  }

  void _saveBoardState() {
    if (_engine.phase != GamePhase.playing) return;
    unawaited(
      _storage.setString(
        _boardKey(_engine.isDailyMode),
        _engine.serializeBoard(),
      ),
    );
  }

  void _loadBoardState() {
    final String? saved = _storage.getString(_boardKey(_engine.isDailyMode));
    if (saved != null && _engine.deserializeBoard(saved)) {
      return;
    }
    _engine.phase = GamePhase.title;
  }

  void _handleGameOver() {
    _feedback.playGameOver();
    unawaited(_storage.remove(_boardKey(_engine.isDailyMode)));
  }

  void _handleHighScore(bool isDaily, int score) {
    _saveScores();
    unawaited(_network.submitScore(isDaily, score));
  }

  void _switchMode() {
    if (_engine.phase == GamePhase.playing) _saveBoardState();
    _engine.isDailyMode = !_engine.isDailyMode;
    _engine.activeDaySeed = utcDateSeed();
    _loadScores();
    _engine.particles.clear();
    _engine.shockwaves.clear();
    _engine.floatingTexts.clear();
    final String? saved = _storage.getString(_boardKey(_engine.isDailyMode));
    if (saved == null || !_engine.deserializeBoard(saved)) {
      _engine.reset();
    }
    setState(() {});
  }

  Future<void> _openNameModal({required bool isEdit}) async {
    final String? entered = await showNeonNameModal(
      context,
      currentName: _network.username,
      isEdit: isEdit,
    );
    if (entered != null) {
      await _network.registerProfile(entered);
    }
  }

  double _toBoxX(Offset localPos, Size renderSize) {
    final double scale = math.min(
      renderSize.width / kBoxWidth,
      renderSize.height / kBoxHeight,
    );
    final double offsetX = (renderSize.width - kBoxWidth * scale) * 0.5;
    return (localPos.dx - offsetX) / math.max(scale, 0.001);
  }

  @override
  Widget build(BuildContext context) {
    final RivalInfo rival =
        _network.computeNextRival(_engine.isDailyMode, _engine.score);

    return Scaffold(
      backgroundColor: kBgColor,
      body: SafeArea(
        child: Column(
          children: [
            TopHudBar(
              score: _engine.score,
              highScore: _engine.activeHighScore,
              rival: rival,
              isDailyMode: _engine.isDailyMode,
              isMuted: _feedback.isMuted,
              holdLevel: _engine.holdLevel,
              nextLevel: _engine.nextLevel,
              elapsedTime: _engine.elapsedTime,
              onToggleMode: _switchMode,
              onToggleMute: () {
                unawaited(_feedback.toggleMute().then((_) {
                  if (mounted) setState(() {});
                }));
              },
              onRestart: () {
                unawaited(_storage.remove(_boardKey(_engine.isDailyMode)));
                _engine.reset();
                setState(() {});
              },
              onOpenName: () => unawaited(_openNameModal(isEdit: true)),
              onHoldSwap: () {
                _engine.doHoldSwap();
                setState(() {});
              },
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final Size playSize = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    return Stack(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanDown: (details) {
                            if (_engine.phase == GamePhase.playing) {
                              _engine.setAimX(
                                _toBoxX(details.localPosition, playSize),
                              );
                            }
                          },
                          onPanUpdate: (details) {
                            if (_engine.phase == GamePhase.playing) {
                              _engine.setAimX(
                                _toBoxX(details.localPosition, playSize),
                              );
                            }
                          },
                          onPanEnd: (_) {
                            if (_engine.phase == GamePhase.playing) {
                              _engine.dropCurrentOrb();
                            }
                          },
                          onTapUp: (details) {
                            if (_engine.phase == GamePhase.playing) {
                              _engine.setAimX(
                                _toBoxX(details.localPosition, playSize),
                              );
                              _engine.dropCurrentOrb();
                            }
                          },
                          child: CustomPaint(
                            size: playSize,
                            painter: GameCanvasPainter(engine: _engine),
                          ),
                        ),
                        if (_ready && _engine.phase == GamePhase.title)
                          _buildTitleOverlay(),
                        if (_engine.phase == GamePhase.gameOver)
                          _buildGameOverOverlay(),
                      ],
                    );
                  },
                ),
              ),
            ),
            EvolutionRingBar(
              maxTierReached: _engine.maxTierReached,
              elapsedTime: _engine.elapsedTime,
            ),
            GlobalNetworkPanel(
              isDailyMode: _engine.isDailyMode,
              totalPlayers: _network.totalPlayers,
              playerId: _network.playerId,
              board: _engine.isDailyMode
                  ? _network.dailyBoard
                  : _network.classicBoard,
              ticker: _network.ticker,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleOverlay() {
    return GestureDetector(
      onTap: () {
        _engine.reset();
        setState(() {});
      },
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'NEON SHAPE-MERGE',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: kNeonCyan,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
                shadows: [Shadow(color: kNeonCyan, blurRadius: 18)],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'DRAG TO AIM  •  RELEASE TO DROP',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'TAP TO START',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    return GestureDetector(
      onTap: () {
        _engine.reset();
        setState(() {});
      },
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'GAME OVER',
              style: TextStyle(
                color: kDangerRed,
                fontSize: 36,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _engine.isDailyMode ? 'DAILY FINAL SCORE' : 'FINAL SCORE',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${_engine.score}',
              style: const TextStyle(
                color: kNeonCyan,
                fontSize: 34,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'TAP TO RESTART',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
