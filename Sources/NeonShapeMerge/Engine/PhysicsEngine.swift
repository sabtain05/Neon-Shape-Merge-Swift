import Foundation
import SwiftUI

struct EngineCallbacks {
    var onDrop: ((Int) -> Void)?
    var onSwap: (() -> Void)?
    var onCollision: ((Double, Int) -> Void)?
    var onMerge: ((Int, Int) -> Void)?
    var onSupernova: (() -> Void)?
    var onGameOver: (() -> Void)?
    var onHighScore: ((Bool, Int) -> Void)?
    var onHighTierMerge: ((Int) -> Void)?
    var onBoardChanged: (() -> Void)?
}

@MainActor
final class PhysicsEngine: ObservableObject {
    @Published var phase: GamePhase = .title
    @Published var isDailyMode: Bool = false
    @Published var score: Int = 0
