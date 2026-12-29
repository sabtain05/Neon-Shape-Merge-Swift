import 'package:flutter/material.dart';

import '../engine/constants.dart';
import '../rendering/game_canvas.dart';
import '../services/network_service.dart';

class TopHudBar extends StatelessWidget {
  final int score;
  final int highScore;
  final RivalInfo rival;
  final bool isDailyMode;
  final bool isMuted;
  final int holdLevel;
  final int nextLevel;
  final double elapsedTime;
  final VoidCallback onToggleMode;
  final VoidCallback onToggleMute;
  final VoidCallback onRestart;
  final VoidCallback onOpenName;
  final VoidCallback onHoldSwap;

  const TopHudBar({
    super.key,
    required this.score,
    required this.highScore,
    required this.rival,
    required this.isDailyMode,
    required this.isMuted,
    required this.holdLevel,
    required this.nextLevel,
    required this.elapsedTime,
    required this.onToggleMode,
    required this.onToggleMute,
    required this.onRestart,
    required this.onOpenName,
    required this.onHoldSwap,
  });

  @override
  Widget build(BuildContext context) {
    final Color modeCol = isDailyMode ? kNeonGold : kNeonCyan;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      'SCORE ',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        '$score',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'HIGH: $highScore',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                _buildRivalText(),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            children: [
              Row(
                children: [
                  _PillButton(
                    label: isDailyMode ? 'DAILY' : 'CLASSIC',
                    color: modeCol,
                    onTap: onToggleMode,
                  ),
                  const SizedBox(width: 5),
                  _PillButton(
                    label: isMuted ? 'SFX OFF' : 'SFX ON',
                    color: isMuted ? kDangerRed : kNeonCyan,
                    onTap: onToggleMute,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  _PillButton(
                    label: 'RESTART',
                    color: const Color(0xFFFF6E6E),
                    onTap: onRestart,
                  ),
                  const SizedBox(width: 5),
                  _PillButton(
                    label: 'NAME',
                    color: Colors.white,
                    onTap: onOpenName,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 8),
          _SlotBox(
            label: holdLevel >= 0 ? 'USE' : 'HOLD',
            borderColor: holdLevel >= 0 ? kNeonGold : kNeonCyan,
            orbLevel: holdLevel,
            angle: elapsedTime * 0.5,
            onTap: onHoldSwap,
          ),
          const SizedBox(width: 6),
          _SlotBox(
            label: 'NEXT',
            borderColor: Colors.white.withValues(alpha: 0.4),
            orbLevel: nextLevel,
            angle: elapsedTime * 0.6,
          ),
        ],
      ),
    );
  }

  Widget _buildRivalText() {
    if (rival.name != null) {
      return Text(
        'RIVAL: +${rival.pointsNeeded} to pass ${rival.name}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: kNeonGold,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      );
    }
    if (rival.isRankOne) {
      return const Text(
        'RANK #1 IN ARENA!',
        style: TextStyle(
          color: kNeonCyan,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      );
    }
    return const SizedBox(height: 13);
  }
}

class _PillButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PillButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.65)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}

class _SlotBox extends StatelessWidget {
  final String label;
  final Color borderColor;
  final int orbLevel;
  final double angle;
  final VoidCallback? onTap;

  const _SlotBox({
    required this.label,
    required this.borderColor,
    required this.orbLevel,
    required this.angle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 58,
        decoration: BoxDecoration(
          color: kPanelBg.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor.withValues(alpha: 0.7)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: borderColor,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            if (orbLevel >= 0)
              MiniOrbWidget(
                level: orbLevel,
                radius: 13.0,
                angle: angle,
              )
            else
              Text(
                'TAP',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class EvolutionRingBar extends StatelessWidget {
  final int maxTierReached;
  final double elapsedTime;

  const EvolutionRingBar({
    super.key,
    required this.maxTierReached,
    required this.elapsedTime,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(10, (i) {
          final bool unlocked = i <= maxTierReached;
          return MiniOrbWidget(
            level: i,
            radius: 5.5 + i * 0.72,
            alpha: unlocked ? 1.0 : 0.25,
            angle: unlocked ? elapsedTime * 0.5 : 0.0,
          );
        }),
      ),
    );
  }
}
