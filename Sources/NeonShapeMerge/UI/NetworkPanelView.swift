import SwiftUI

struct NetworkPanelView: View {
    let isDailyMode: Bool
    let totalPlayers: Int
    let playerId: String
    let board: [LeaderboardEntry]
    let ticker: [String]

    var body: some View {
        let modeCol = isDailyMode ? GameConstants.neonGold : GameConstants.neonCyan
        VStack(spacing: 4) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("GLOBAL NETWORK")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(GameConstants.neonCyan)
                    Text("Players: \(totalPlayers)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Text("LIVE FEED")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(GameConstants.neonCyan)
                        .padding(.top, 3)

                    if ticker.isEmpty {
                        Text("Waiting for Tier 8+ merges...")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.45))
                    } else {
                        ForEach(Array(ticker.prefix(3).enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.82))
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isDailyMode ? "DAILY TOP 5" : "CLASSIC TOP 5")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(modeCol)
                        .padding(.bottom, 1)

                    if board.isEmpty {
                        Text("No scores yet")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.5))
                    } else {
                        ForEach(Array(board.prefix(5).enumerated()), id: \.element.id) { index, entry in
                            let isSelf = entry.id == playerId
                            let rowCol: Color = isSelf
                                ? GameConstants.neonCyan
                                : (index == 0 ? GameConstants.neonGold : .white.opacity(0.9))
                            HStack(spacing: 4) {
                                Text("\(index + 1). \(entry.name)")
                                    .font(.system(size: 11, weight: (isSelf || index == 0) ? .heavy : .medium))
                                    .foregroundColor(rowCol)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text("\(entry.score)")
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .foregroundColor(rowCol)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text("A Sabtain Ali production")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white.opacity(0.42))
                .padding(.top, 2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(GameConstants.panelBg)
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(GameConstants.neonCyan.opacity(0.45)),
            alignment: .top
        )
    }
}
