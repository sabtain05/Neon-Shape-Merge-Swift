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
