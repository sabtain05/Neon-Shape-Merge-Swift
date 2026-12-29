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
            let bodyGradient = Gradient(stops: [
                .init(color: Color(red: 10 / 255, green: 15 / 255, blue: 33 / 255).opacity(alpha), location: 0.0),
                .init(color: baseCol.opacity(0.48 * alpha), location: 0.72),
                .init(color: baseCol.opacity(0.95 * alpha), location: 1.0)
            ])
            layer.fill(
                Path(ellipseIn: bodyRect),
                with: .radialGradient(bodyGradient, center: .zero, startRadius: 0, endRadius: sr)
            )

            let specCenter = CGPoint(x: -sr * 0.30, y: -sr * 0.32)
            let specR = sr * 0.38
            let specRect = CGRect(x: specCenter.x - specR, y: specCenter.y - specR, width: specR * 2, height: specR * 2)
            let specGrad = Gradient(colors: [.white.opacity(0.58 * alpha), .white.opacity(0)])
            layer.fill(
                Path(ellipseIn: specRect),
                with: .radialGradient(specGrad, center: specCenter, startRadius: 0, endRadius: specR)
            )

            layer.drawLayer { glyphLayer in
                glyphLayer.rotate(by: .radians(angle))
                drawTierGlyph(in: &glyphLayer, radius: sr, level: level, alpha: alpha)
            }

            let rimWidth = max(1.4, sr * 0.075)
            let rimInset = rimWidth * 0.4
            let rimRect = bodyRect.insetBy(dx: rimInset, dy: rimInset)
            layer.stroke(
                Path(ellipseIn: rimRect),
                with: .color(Color.white.opacity(0.75 * alpha)),
                lineWidth: rimWidth
            )

            if flash > 0.01 {
                layer.fill(
                    Path(ellipseIn: bodyRect),
                    with: .color(Color.white.opacity(min(max(flash, 0), 1) * alpha))
                )
            }
        }
    }

    private static func drawTierGlyph(
        in context: inout GraphicsContext,
        radius r: Double,
        level: Int,
        alpha: Double
    ) {
        let col = Color.white.opacity(0.92 * alpha)
        let sw = max(1.2, r * 0.085)
        let style = StrokeStyle(lineWidth: sw, lineCap: .round, lineJoin: .round)

        switch level {
        case 0:
            let gR = r * 0.24
            context.stroke(Path(ellipseIn: CGRect(x: -gR, y: -gR, width: gR * 2, height: gR * 2)), with: .color(col), style: style)
        case 1:
            let dR = r * 0.12
            context.fill(Path(ellipseIn: CGRect(x: -r * 0.25 - dR, y: -dR, width: dR * 2, height: dR * 2)), with: .color(col))
            context.fill(Path(ellipseIn: CGRect(x: r * 0.25 - dR, y: -dR, width: dR * 2, height: dR * 2)), with: .color(col))
        case 2:
            context.stroke(polygonPath(radius: r * 0.38, sides: 3), with: .color(col), style: style)
        case 3:
            context.stroke(polygonPath(radius: r * 0.40, sides: 4), with: .color(col), style: style)
        case 4:
            context.stroke(polygonPath(radius: r * 0.42, sides: 5), with: .color(col), style: style)
        case 5:
            context.stroke(polygonPath(radius: r * 0.44, sides: 6), with: .color(col), style: style)
        case 6:
            context.stroke(starPath(outerR: r * 0.48, innerR: r * 0.24, points: 4), with: .color(col), style: style)
        case 7:
            context.stroke(starPath(outerR: r * 0.48, innerR: r * 0.25, points: 6), with: .color(col), style: style)
            let ringR = r * 0.58
            context.stroke(Path(ellipseIn: CGRect(x: -ringR, y: -ringR, width: ringR * 2, height: ringR * 2)), with: .color(col), lineWidth: sw * 0.7)
        case 8:
            context.stroke(polygonPath(radius: r * 0.50, sides: 8), with: .color(col), style: style)
            context.stroke(polygonPath(radius: r * 0.26, sides: 4), with: .color(col), style: style)
        default:
            context.stroke(starPath(outerR: r * 0.54, innerR: r * 0.28, points: 8), with: .color(col), style: style)
            let cR = r * 0.18
            context.fill(Path(ellipseIn: CGRect(x: -cR, y: -cR, width: cR * 2, height: cR * 2)), with: .color(col))
        }
    }

    private static func polygonPath(radius: Double, sides: Int) -> Path {
        var path = Path()
        for i in 0..<sides {
            let a = (Double(i) * 2.0 * Double.pi / Double(sides)) - Double.pi * 0.5
            let pt = CGPoint(x: cos(a) * radius, y: sin(a) * radius)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    private static func starPath(outerR: Double, innerR: Double, points: Int) -> Path {
        var path = Path()
        let total = points * 2
        for i in 0..<total {
            let r = (i % 2 == 0) ? outerR : innerR
            let a = (Double(i) * Double.pi / Double(points)) - Double.pi * 0.5
            let pt = CGPoint(x: cos(a) * r, y: sin(a) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}
