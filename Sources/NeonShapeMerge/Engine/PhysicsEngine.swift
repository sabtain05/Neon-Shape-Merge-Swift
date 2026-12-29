import Foundation
import SwiftUI

struct EngineCallbacks {
    var onDrop: ((Int) -> Void)?
    var onSwap: (() -> Void)?
    var onCollision: ((Double, Int) -> Void)?
    var onMerge: ((Int, Int) -> Void)?
    var onSupernova: (() -> Void)?
    var onGameOver: (() -> Void)?
