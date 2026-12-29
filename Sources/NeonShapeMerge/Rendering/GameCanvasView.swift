import SwiftUI

struct GameCanvasView: View {
    let engine: PhysicsEngine

    var body: some View {
        Canvas { context, size in
            let scaleX = size.width / GameConstants.boxWidth
            let scaleY = size.height / GameConstants.boxHeight
            let scale = min(scaleX, scaleY)
            let offsetX = (size.width - GameConstants.boxWidth * scale) * 0.5
            let offsetY = (size.height - GameConstants.boxHeight * scale) * 0.5

            let shakeX = engine.screenShake > 0.01 ? Double.random(in: -1...1) * engine.screenShake : 0
            let shakeY = engine.screenShake > 0.01 ? Double.random(in: -1...1) * engine.screenShake : 0

            context.drawLayer { scene in
                scene.translateBy(x: offsetX + shakeX * scale, y: offsetY + shakeY * scale)
                scene.scaleBy(x: scale, y: scale)

                let boxRect = CGRect(x: 0, y: 0, width: GameConstants.boxWidth, height: GameConstants.boxHeight)
                let boxPath = Path(roundedRect: boxRect, cornerRadius: 14)

                scene.drawLayer { clipped in
                    clipped.clip(to: boxPath)
                    drawReactiveGrid(in: &clipped, boxRect: boxRect)
                    drawDangerLine(in: &clipped)
                    drawGhostAim(in: &clipped)

                    for orb in engine.orbs {
                        OrbRenderer.drawNeonOrb(
                            in: &clipped,
                            center: CGPoint(x: orb.x, y: orb.y),
                            radius: orb.radius,
                            level: orb.level,
                            scale: orb.scaleAnim,
                            angle: orb.angle,
                            squash: orb.squash,
                            flash: orb.flash
                        )
                    }

                    if engine.phase == .playing && engine.dropTimer <= 0 {
                        OrbRenderer.drawNeonOrb(
                            in: &clipped,
                            center: CGPoint(x: engine.hoverX, y: GameConstants.spawnOffsetY),
                            radius: GameConstants.levelRadii[engine.currentLevel],
                            level: engine.currentLevel,
                            angle: engine.elapsedTime * 0.8,
                            flash: 0.08
                        )
                    }

                    drawShockwaves(in: &clipped)
                    drawParticles(in: &clipped)
                    drawFloatingTexts(in: &clipped)
                }

                let borderCol = engine.isDailyMode ? GameConstants.neonGold : GameConstants.neonCyan
                scene.stroke(boxPath, with: .color(borderCol.opacity(0.65)), lineWidth: 3.0)
            }
        }
    }

    private func drawReactiveGrid(in context: inout GraphicsContext, boxRect: CGRect) {
        let bgGrad = Gradient(colors: [
            Color(red: 10 / 255, green: 16 / 255, blue: 36 / 255),
            Color(red: 5 / 255, green: 8 / 255, blue: 20 / 255)
        ])
        context.fill(
            Path(boxRect),
            with: .radialGradient(
                bgGrad,
                center: CGPoint(x: boxRect.midX, y: boxRect.midY),
                startRadius: 0,
                endRadius: GameConstants.boxHeight * 0.7
            )
        )

        var gridPath = Path()
        let cols = 12
        let rows = 15
        for i in 1..<cols {
            let x = Double(i) * (GameConstants.boxWidth / Double(cols))
            gridPath.move(to: CGPoint(x: x, y: 0))
            gridPath.addLine(to: CGPoint(x: x, y: GameConstants.boxHeight))
        }
        for j in 1..<rows {
            let y = Double(j) * (GameConstants.boxHeight / Double(rows))
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: GameConstants.boxWidth, y: y))
        }
        context.stroke(gridPath, with: .color(GameConstants.neonCyan.opacity(0.08)), lineWidth: 1.2)

        for sw in engine.shockwaves.suffix(4) {
            let a = min(max(sw.life / sw.maxLife, 0), 1)
            let rect = CGRect(x: sw.x - sw.radius, y: sw.y - sw.radius, width: sw.radius * 2, height: sw.radius * 2)
            context.drawLayer { wave in
                wave.addFilter(.blur(radius: 10))
                wave.stroke(
                    Path(ellipseIn: rect),
                    with: .color(GameConstants.neonCyan.opacity(0.18 * a)),
                    lineWidth: 16 * a
                )
            }
        }

        if engine.dangerGlow > 0.01 {
            let pulse = 0.35 + 0.25 * sin(engine.elapsedTime * 10.0)
            let dangerRect = CGRect(x: 0, y: 0, width: GameConstants.boxWidth, height: GameConstants.boxHeight * 0.24)
            let grad = Gradient(colors: [
                GameConstants.dangerRed.opacity(min(engine.dangerGlow * pulse, 0.7)),
                GameConstants.dangerRed.opacity(0)
            ])
            context.fill(
                Path(dangerRect),
                with: .linearGradient(grad, startPoint: .zero, endPoint: CGPoint(x: 0, y: dangerRect.height))
            )
        }
    }

    private func drawDangerLine(in context: inout GraphicsContext) {
        let alpha = 0.5 + 0.45 * sin(engine.elapsedTime * (4.0 + engine.dangerGlow * 10.0))
        var path = Path()
        var x = 0.0
        while x < GameConstants.boxWidth {
            path.move(to: CGPoint(x: x, y: GameConstants.dangerOffsetY))
            path.addLine(to: CGPoint(x: min(x + 12.0, GameConstants.boxWidth), y: GameConstants.dangerOffsetY))
            x += 22.0
        }
        context.stroke(
            path,
            with: .color(GameConstants.dangerRed.opacity(min(max(alpha, 0), 1))),
            style: StrokeStyle(lineWidth: 2.5 + engine.dangerGlow * 1.5, lineCap: .round)
        )
    }

    private func drawGhostAim(in context: inout GraphicsContext) {
        guard engine.phase == .playing, engine.dropTimer <= 0 else { return }
        let r = GameConstants.levelRadii[engine.currentLevel]
        let ghostY = engine.computeGhostY(x: engine.hoverX, radius: r)
        let curCol = GameConstants.levelColors[engine.currentLevel]

        var dash = Path()
        var y = GameConstants.spawnOffsetY + r
        while y < ghostY - r {
            dash.move(to: CGPoint(x: engine.hoverX, y: y))
            dash.addLine(to: CGPoint(x: engine.hoverX, y: min(y + 9.0, ghostY - r)))
            y += 18.0
        }
        context.stroke(dash, with: .color(curCol.opacity(0.38)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))

        let ringRect = CGRect(x: engine.hoverX - r, y: ghostY - r, width: r * 2, height: r * 2)
        context.stroke(Path(ellipseIn: ringRect), with: .color(curCol.opacity(0.34)), lineWidth: 2.2)
    }

    private func drawShockwaves(in context: inout GraphicsContext) {
        context.drawLayer { layer in
            layer.blendMode = .plusLighter
            for sw in engine.shockwaves {
                let a = min(max(sw.life / sw.maxLife, 0), 1)
                let rect = CGRect(x: sw.x - sw.radius, y: sw.y - sw.radius, width: sw.radius * 2, height: sw.radius * 2)
                layer.stroke(Path(ellipseIn: rect), with: .color(sw.color.opacity(a * 0.78)), lineWidth: max(1.5, 5.0 * a))
            }
        }
    }

    private func drawParticles(in context: inout GraphicsContext) {
        context.drawLayer { layer in
            layer.blendMode = .plusLighter
            for p in engine.particles {
                let a = min(max(p.life / p.maxLife, 0), 1)
                let pos = CGPoint(x: p.x, y: p.y)
                let tail = CGPoint(x: p.x - p.vx * 0.025, y: p.y - p.vy * 0.025)

                var line = Path()
                line.move(to: pos)
                line.addLine(to: tail)
                layer.stroke(line, with: .color(p.color.opacity(a * 0.6)), style: StrokeStyle(lineWidth: max(1.0, p.radius * a * 0.9), lineCap: .round))

                let r1 = p.radius * a
                layer.fill(Path(ellipseIn: CGRect(x: pos.x - r1, y: pos.y - r1, width: r1 * 2, height: r1 * 2)), with: .color(.white.opacity(a * 0.72)))

                let r2 = r1 * 1.4
                layer.fill(Path(ellipseIn: CGRect(x: pos.x - r2, y: pos.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(p.color.opacity(a * 0.55)))
            }
        }
    }

    private func drawFloatingTexts(in context: inout GraphicsContext) {
        for t in engine.floatingTexts {
            let a = min(max(t.life / t.maxLife, 0), 1)
            let resolved = context.resolve(
                Text(t.text)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(t.color.opacity(a))
            )
            context.draw(resolved, at: CGPoint(x: t.x, y: t.y), anchor: .center)
        }
    }
}

struct MiniOrbView: View {
    let level: Int
    let radius: Double
    var alpha: Double = 1.0
    var angle: Double = 0.0

    var body: some View {
        let dim = radius * 2.6
        Canvas { context, size in
            OrbRenderer.drawNeonOrb(
                in: &context,
                center: CGPoint(x: size.width * 0.5, y: size.height * 0.5),
                radius: radius,
                level: level,
                angle: angle,
                alpha: alpha
            )
        }
        .frame(width: dim, height: dim)
    }
}
