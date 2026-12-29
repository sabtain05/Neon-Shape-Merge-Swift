import SwiftUI

enum OrbRenderer {
    static func drawNeonOrb(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: Double,
        level: Int,
        scale: Double = 1.0,
        angle: Double = 0.0,
        squash: Double = 0.0,
        flash: Double = 0.0,
        alpha: Double = 1.0
    ) {
        let sr = radius * scale
