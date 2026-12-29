import 'package:flutter/material.dart';

import '../engine/constants.dart';
import '../engine/models.dart';

class GlobalNetworkPanel extends StatelessWidget {
  final bool isDailyMode;
  final int totalPlayers;
  final String playerId;
  final List<LeaderboardEntry> board;
  final List<String> ticker;

  const GlobalNetworkPanel({
    super.key,
    required this.isDailyMode,
    required this.totalPlayers,
    required this.playerId,
    required this.board,
    required this.ticker,
  });

  @override
  Widget build(BuildContext context) {
    final Color modeCol = isDailyMode ? kNeonGold : kNeonCyan;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      decoration: BoxDecoration(
        color: kPanelBg,
        border: Border(
          top: BorderSide(color: kNeonCyan.withValues(alpha: 0.45)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GLOBAL NETWORK',
                      style: TextStyle(
                        color: kNeonCyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Players: $totalPlayers',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'LIVE FEED',
                      style: TextStyle(
                        color: kNeonCyan,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (ticker.isEmpty)
                      Text(
                        'Waiting for Tier 8+ merges...',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 10,
                        ),
                      )
                    else
                      for (final line in ticker.take(3))
                        Text(
                          line,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 10,
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDailyMode ? 'DAILY TOP 5' : 'CLASSIC TOP 5',
                      style: TextStyle(
                        color: modeCol,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (board.isEmpty)
                      Text(
                        'No scores yet',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 11,
                        ),
                      )
                    else
                      for (int i = 0; i < board.length && i < 5; i++)
                        _LeaderboardRow(
                          rank: i + 1,
                          entry: board[i],
                          isSelf: board[i].id == playerId,
                        ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'A Sabtain Ali production',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.42),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final int rank;
  final LeaderboardEntry entry;
  final bool isSelf;

  const _LeaderboardRow({
    required this.rank,
    required this.entry,
    required this.isSelf,
  });

  @override
  Widget build(BuildContext context) {
    final Color col = isSelf
        ? kNeonCyan
        : (rank == 1 ? kNeonGold : Colors.white.withValues(alpha: 0.9));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$rank. ${entry.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: col,
                fontSize: 11,
                fontWeight: (isSelf || rank == 1)
                    ? FontWeight.w800
                    : FontWeight.w500,
              ),
            ),
          ),
          Text(
            '${entry.score}',
            style: TextStyle(
              color: col,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
