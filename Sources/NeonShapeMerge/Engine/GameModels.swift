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
    var mass: Double
    var dead: Bool = false
    var armed: Bool = false
    var scaleAnim: Double = 0
    var angle: Double = 0
    var angVel: Double = 0
    var squash: Double = 0
    var flash: Double = 0
}

struct Particle {
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var color: Color
    var life: Double
    var maxLife: Double
    var radius: Double
}

struct Shockwave {
    var x: Double
    var y: Double
    var radius: Double
    var maxRadius: Double
    var color: Color
    var life: Double
    var maxLife: Double
}

struct FloatingText {
    var x: Double
    var y: Double
    var text: String
    var color: Color
    var life: Double
    var maxLife: Double
}

struct MergeEvent {
    let x: Double
    let y: Double
    let nextLevel: Int
    let v1x: Double
    let v1y: Double
    let v2x: Double
    let v2y: Double
}

struct LeaderboardEntry: Identifiable, Equatable {
    let id: String
    let name: String
    let score: Int
}

struct RivalInfo: Equatable {
    let name: String?
    let pointsNeeded: Int
    let isRankOne: Bool

    static let none = RivalInfo(name: nil, pointsNeeded: 0, isRankOne: false)
}
