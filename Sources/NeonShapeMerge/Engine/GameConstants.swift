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

    static let bgColor = Color(red: 10 / 255, green: 15 / 255, blue: 30 / 255)
    static let panelBg = Color(red: 15 / 255, green: 20 / 255, blue: 40 / 255)
    static let neonCyan = Color(red: 0, green: 1, blue: 1)
    static let neonGold = Color(red: 1, green: 215 / 255, blue: 0)
    static let dangerRed = Color(red: 1, green: 30 / 255, blue: 56 / 255)

    static let levelColors: [Color] = [
        Color(red: 0, green: 1, blue: 1),
        Color(red: 1, green: 0, blue: 1),
        Color(red: 0, green: 1, blue: 110 / 255),
        Color(red: 1, green: 240 / 255, blue: 40 / 255),
        Color(red: 1, green: 145 / 255, blue: 0),
        Color(red: 1, green: 85 / 255, blue: 175 / 255),
        Color(red: 155 / 255, green: 70 / 255, blue: 1),
        Color(red: 0, green: 250 / 255, blue: 170 / 255),
        Color(red: 1, green: 215 / 255, blue: 0),
        Color.white
    ]

    static let levelRadii: [Double] = [
        16.0, 21.0, 27.0, 35.0, 46.0, 60.0, 78.0, 101.0, 131.0, 170.0
    ]
}
