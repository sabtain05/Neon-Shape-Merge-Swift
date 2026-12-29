import SwiftUI

struct TopHudBar: View {
    let score: Int
    let highScore: Int
    let rival: RivalInfo
    let isDailyMode: Bool
    let isMuted: Bool
    let holdLevel: Int
    let nextLevel: Int
    let elapsedTime: Double
    let onToggleMode: () -> Void
    let onToggleMute: () -> Void
    let onRestart: () -> Void
    let onOpenName: () -> Void
    let onHoldSwap: () -> Void

    var body: some View {
        let modeCol = isDailyMode ? GameConstants.neonGold : GameConstants.neonCyan
        HStack(alignment: .top, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("SCORE")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white.opacity(0.72))
                    Text("\(score)")
                        .font(.system(size: 21, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Text("HIGH: \(highScore)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.65))
                rivalLabel
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    PillButton(label: isDailyMode ? "DAILY" : "CLASSIC", color: modeCol, action: onToggleMode)
                    PillButton(label: isMuted ? "SFX OFF" : "SFX ON", color: isMuted ? GameConstants.dangerRed : GameConstants.neonCyan, action: onToggleMute)
                }
                HStack(spacing: 5) {
                    PillButton(label: "RESTART", color: Color(red: 1, green: 110 / 255, blue: 110 / 255), action: onRestart)
                    PillButton(label: "NAME", color: .white, action: onOpenName)
                }
            }

            SlotBox(
                label: holdLevel >= 0 ? "USE" : "HOLD",
                borderColor: holdLevel >= 0 ? GameConstants.neonGold : GameConstants.neonCyan,
                orbLevel: holdLevel,
                angle: elapsedTime * 0.5,
                action: onHoldSwap
            )

            SlotBox(
                label: "NEXT",
                borderColor: .white.opacity(0.4),
                orbLevel: nextLevel,
                angle: elapsedTime * 0.6,
                action: nil
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var rivalLabel: some View {
        if let name = rival.name {
            Text("RIVAL: +\(rival.pointsNeeded) to pass \(name)")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(GameConstants.neonGold)
                .lineLimit(1)
        } else if rival.isRankOne {
            Text("RANK #1 IN ARENA!")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(GameConstants.neonCyan)
        } else {
            Text(" ")
                .font(.system(size: 10))
        }
    }
}

struct PillButton: View {
    let label: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 9.5, weight: .heavy))
                .foregroundColor(color)
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
                .background(color.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(color.opacity(0.65), lineWidth: 1)
                )
                .cornerRadius(7)
        }
        .buttonStyle(.plain)
    }
}

struct SlotBox: View {
    let label: String
    let borderColor: Color
    let orbLevel: Int
    let angle: Double
    let action: (() -> Void)?

    var body: some View {
        let content = VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .heavy))
                .foregroundColor(borderColor)
            if orbLevel >= 0 {
                MiniOrbView(level: orbLevel, radius: 12.5, angle: angle)
            } else {
                Text("TAP")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(.white.opacity(0.35))
                    .frame(height: 32)
            }
        }
        .frame(width: 50, height: 56)
        .background(GameConstants.panelBg.opacity(0.92))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(borderColor.opacity(0.7), lineWidth: 1.2)
        )
        .cornerRadius(10)

        if let action {
            Button(action: action) { content }
                .buttonStyle(.plain)
        } else {
            content
        }
    }
}

struct EvolutionRingBar: View {
    let maxTierReached: Int
    let elapsedTime: Double

    var body: some View {
        HStack {
            ForEach(0..<10, id: \.self) { i in
                let unlocked = i <= maxTierReached
                MiniOrbView(
                    level: i,
                    radius: 5.5 + Double(i) * 0.72,
                    alpha: unlocked ? 1.0 : 0.25,
                    angle: unlocked ? elapsedTime * 0.5 : 0.0
                )
                if i < 9 { Spacer(minLength: 0) }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
    }
}
