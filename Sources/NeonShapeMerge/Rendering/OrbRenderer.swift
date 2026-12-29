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
        guard sr >= 1.0, alpha > 0.01 else { return }

        let baseCol = GameConstants.levelColors[min(max(level, 0), 9)]
        let sqX = 1.0 + squash
        let sqY = 1.0 - squash * 0.75

        context.drawLayer { layer in
            layer.translateBy(x: center.x, y: center.y)
            layer.scaleBy(x: sqX, y: sqY)

            let haloRect = CGRect(x: -sr * 1.12, y: -sr * 1.12, width: sr * 2.24, height: sr * 2.24)
            layer.drawLayer { halo in
                halo.addFilter(.blur(radius: sr * 0.36))
                halo.fill(
                    Path(ellipseIn: haloRect),
                    with: .color(baseCol.opacity(0.42 * alpha))
                )
            }

            let bodyRect = CGRect(x: -sr, y: -sr, width: sr * 2, height: sr * 2)
