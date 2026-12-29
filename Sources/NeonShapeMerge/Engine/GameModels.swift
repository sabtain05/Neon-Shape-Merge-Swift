import SwiftUI

enum GamePhase {
    case title
    case playing
    case gameOver
}

struct Orb {
    var x: Double
    var y: Double
    var vx: Double = 0
    var vy: Double = 0
    var level: Int
    var radius: Double
