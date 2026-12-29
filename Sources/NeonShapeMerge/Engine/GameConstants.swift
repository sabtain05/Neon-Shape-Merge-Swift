import SwiftUI

enum GameConstants {
    static let boxWidth: Double = 600.0
    static let boxHeight: Double = 750.0
    static let dangerOffsetY: Double = 88.0
    static let spawnOffsetY: Double = 26.0
    static let gravity: Double = 2000.0
    static let fixedDt: Double = 1.0 / 120.0
    static let substeps: Int = 8
    static let restitution: Double = 0.2
    static let friction: Double = 0.99
    static let dropCooldown: Double = 0.45

    static let firebaseDbUrl = "https://neonshapemerge-default-rtdb.firebaseio.com"
