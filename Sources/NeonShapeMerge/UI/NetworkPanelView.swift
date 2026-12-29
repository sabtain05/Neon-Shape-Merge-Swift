import SwiftUI

struct NetworkPanelView: View {
    let isDailyMode: Bool
    let totalPlayers: Int
    let playerId: String
    let board: [LeaderboardEntry]
    let ticker: [String]

    var body: some View {
