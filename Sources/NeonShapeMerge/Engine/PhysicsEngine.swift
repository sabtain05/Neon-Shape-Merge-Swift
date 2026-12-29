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
    @Published var highScoreClassic: Int = 0
    @Published var highScoreDaily: Int = 0
    @Published var currentLevel: Int = 0
    @Published var nextLevel: Int = 0
    @Published var holdLevel: Int = -1
    @Published var maxTierReached: Int = 0
    @Published var elapsedTime: Double = 0

    var activeDaySeed: Int = utcDateSeed()
    var rng = Xoshiro128()
    var callbacks: EngineCallbacks

    var orbs: [Orb] = []
    var particles: [Particle] = []
    var shockwaves: [Shockwave] = []
    var floatingTexts: [FloatingText] = []

    var queuedAfterNext: Int = -1
    var hoverX: Double = GameConstants.boxWidth * 0.5
    var dropTimer: Double = 0
    var hitstopTimer: Double = 0
    var combo: Int = 0
    var comboTimer: Double = 0
    var dangerGlow: Double = 0
    var screenShake: Double = 0
    private var accumulator: Double = 0

    init(callbacks: EngineCallbacks = EngineCallbacks()) {
        self.callbacks = callbacks
        seedForMode()
        currentLevel = rng.nextInt(in: 0...4)
        nextLevel = rng.nextInt(in: 0...4)
    }

    var activeHighScore: Int {
        get { isDailyMode ? highScoreDaily : highScoreClassic }
        set {
            if isDailyMode { highScoreDaily = newValue }
            else { highScoreClassic = newValue }
        }
    }

    func seedForMode(date: Date = Date()) {
        activeDaySeed = utcDateSeed(date: date)
        if isDailyMode {
            rng.seed(UInt32(truncatingIfNeeded: activeDaySeed) ^ 0x51A7F3C1)
        } else {
            let ms = UInt32(truncatingIfNeeded: Int(date.timeIntervalSince1970 * 1000))
            rng.seed(ms ^ 0x9E3779B9)
        }
    }

    func setAimX(_ boxLocalX: Double) {
        let r = GameConstants.levelRadii[currentLevel]
        hoverX = min(max(boxLocalX, r + 5.0), GameConstants.boxWidth - r - 5.0)
    }

    func advanceQueue() {
        currentLevel = nextLevel
        if queuedAfterNext >= 0 {
            nextLevel = queuedAfterNext
            queuedAfterNext = -1
        } else {
            nextLevel = rng.nextInt(in: 0...4)
        }
        setAimX(hoverX)
    }

    func doHoldSwap() {
        guard phase == .playing else { return }
        callbacks.onSwap?()
        if holdLevel < 0 {
            holdLevel = currentLevel
            advanceQueue()
        } else {
            let retrieved = holdLevel
            holdLevel = -1
            queuedAfterNext = nextLevel
            nextLevel = currentLevel
            currentLevel = retrieved
            setAimX(hoverX)
        }
        callbacks.onBoardChanged?()
    }

    func reset(date: Date = Date()) {
        orbs.removeAll()
        particles.removeAll()
        shockwaves.removeAll()
        floatingTexts.removeAll()
        score = 0
        combo = 0
        comboTimer = 0
        dangerGlow = 0
        dropTimer = 0.15
        hitstopTimer = 0
        screenShake = 0
        accumulator = 0
        holdLevel = -1
        queuedAfterNext = -1
        maxTierReached = 0
        phase = .playing
        seedForMode(date: date)
        currentLevel = rng.nextInt(in: 0...4)
        nextLevel = rng.nextInt(in: 0...4)
        hoverX = GameConstants.boxWidth * 0.5
        callbacks.onBoardChanged?()
    }

    @discardableResult
    func dropCurrentOrb() -> Bool {
        guard phase == .playing, dropTimer <= 0 else { return false }
        let r = GameConstants.levelRadii[currentLevel]
        let clampedX = min(max(hoverX, r + 5.0), GameConstants.boxWidth - r - 5.0)
        orbs.append(
            Orb(
                x: clampedX,
                y: GameConstants.spawnOffsetY,
                level: currentLevel,
                radius: r,
                mass: r * r,
                angVel: Double.random(in: -15...15) * 0.05,
                squash: 0.18,
                flash: 0.25
            )
        )
        if currentLevel > maxTierReached { maxTierReached = currentLevel }
        callbacks.onDrop?(currentLevel)
        dropTimer = GameConstants.dropCooldown
        advanceQueue()
        callbacks.onBoardChanged?()
        return true
    }

    func computeGhostY(x: Double, radius r: Double) -> Double {
        var bestY = GameConstants.boxHeight - r
        for orb in orbs where !orb.dead {
            let dx = x - orb.x
            let rSum = r + orb.radius
            if abs(dx) < rSum {
                let dy = sqrt(max(0.0, rSum * rSum - dx * dx))
                let candY = orb.y - dy
                if candY < bestY { bestY = candY }
            }
        }
        return min(max(bestY, GameConstants.spawnOffsetY), GameConstants.boxHeight - r)
    }

    func triggerGameOver() {
        guard phase != .gameOver else { return }
        phase = .gameOver
        dangerGlow = 1.0
        screenShake = 14.0
        callbacks.onGameOver?()
        if score > activeHighScore {
            activeHighScore = score
            callbacks.onHighScore?(isDailyMode, score)
        } else if score > 0 {
            callbacks.onHighScore?(isDailyMode, score)
        }
    }

    func update(dt: Double) {
        let clampedDt = min(max(dt, 0.0), 0.1)
        elapsedTime += clampedDt
        guard phase == .playing else { return }

        if screenShake > 0 { screenShake = max(0, screenShake - clampedDt * 55.0) }
        if comboTimer > 0 {
            comboTimer -= clampedDt
            if comboTimer <= 0 { combo = 0 }
        }
        if dropTimer > 0 { dropTimer = max(0, dropTimer - clampedDt) }

        if hitstopTimer > 0 {
            hitstopTimer -= clampedDt
        } else {
            accumulator += clampedDt
            while accumulator >= GameConstants.fixedDt {
                stepPhysics(dt: GameConstants.fixedDt)
                accumulator -= GameConstants.fixedDt
            }
        }

        var closestDist = 999.0
        var hitRedLine = false
        for i in orbs.indices {
            if orbs[i].scaleAnim < 1.0 {
                orbs[i].scaleAnim = min(1.0, orbs[i].scaleAnim + clampedDt * 6.5)
            }
            orbs[i].squash = orbs[i].squash > 0.001 ? orbs[i].squash * exp(-12.0 * clampedDt) : 0
            orbs[i].flash = orbs[i].flash > 0.001 ? orbs[i].flash * exp(-9.0 * clampedDt) : 0

            if !orbs[i].dead {
                if !orbs[i].armed && (orbs[i].y - orbs[i].radius > GameConstants.dangerOffsetY + 4.0) {
                    orbs[i].armed = true
                }
                if orbs[i].armed {
                    let distToLine = (orbs[i].y - orbs[i].radius) - GameConstants.dangerOffsetY
                    if distToLine < closestDist { closestDist = distToLine }
                    if orbs[i].y - orbs[i].radius <= GameConstants.dangerOffsetY {
                        hitRedLine = true
                    }
                }
            }
        }

        if hitRedLine {
            triggerGameOver()
            return
        }

        let targetGlow = min(max(1.0 - closestDist / 120.0, 0.0), 1.0)
        dangerGlow += (targetGlow - dangerGlow) * (clampedDt * 8.0)
        updateVfx(dt: clampedDt)
    }

    private func updateVfx(dt: Double) {
        let drag = exp(-2.6 * dt)
        for i in particles.indices {
            particles[i].vx *= drag
            particles[i].vy *= drag
            particles[i].x += particles[i].vx * dt
            particles[i].y += particles[i].vy * dt
            particles[i].life -= dt
        }
        particles.removeAll { $0.life <= 0 }

        for i in shockwaves.indices {
            shockwaves[i].life -= dt
            let prog = 1.0 - min(max(shockwaves[i].life / shockwaves[i].maxLife, 0), 1)
            shockwaves[i].radius = 14.0 + (shockwaves[i].maxRadius - 14.0) * (1.0 - pow(1.0 - prog, 2.5))
        }
        shockwaves.removeAll { $0.life <= 0 }

        for i in floatingTexts.indices {
            floatingTexts[i].y -= 36.0 * dt
            floatingTexts[i].life -= dt
        }
        floatingTexts.removeAll { $0.life <= 0 }
    }

    func stepPhysics(dt: Double) {
        let sdt = dt / Double(GameConstants.substeps)
        var merges: [MergeEvent] = []
        var maxImpact = 0.0
        var maxImpactLvl = 0

        for _ in 0..<GameConstants.substeps {
            for i in orbs.indices where !orbs[i].dead {
                orbs[i].vy += GameConstants.gravity * sdt
                orbs[i].x += orbs[i].vx * sdt
                orbs[i].y += orbs[i].vy * sdt
                orbs[i].angle += orbs[i].angVel * sdt
                orbs[i].angVel *= 0.997

                if orbs[i].x - orbs[i].radius < 0 {
                    let imp = abs(orbs[i].vx)
                    orbs[i].x = orbs[i].radius
                    orbs[i].vx *= -GameConstants.restitution
                    orbs[i].vy *= GameConstants.friction
                    orbs[i].angVel -= orbs[i].vy / max(orbs[i].radius * 2.5, 12.0) * 0.2
                    if imp > 85.0 {
                        orbs[i].squash = min(0.22, imp / 1400.0)
                        if imp > maxImpact { maxImpact = imp; maxImpactLvl = orbs[i].level }
                    }
                } else if orbs[i].x + orbs[i].radius > GameConstants.boxWidth {
                    let imp = abs(orbs[i].vx)
                    orbs[i].x = GameConstants.boxWidth - orbs[i].radius
                    orbs[i].vx *= -GameConstants.restitution
                    orbs[i].vy *= GameConstants.friction
                    orbs[i].angVel += orbs[i].vy / max(orbs[i].radius * 2.5, 12.0) * 0.2
                    if imp > 85.0 {
                        orbs[i].squash = min(0.22, imp / 1400.0)
                        if imp > maxImpact { maxImpact = imp; maxImpactLvl = orbs[i].level }
                    }
                }

                if orbs[i].y + orbs[i].radius > GameConstants.boxHeight {
                    let imp = abs(orbs[i].vy)
                    orbs[i].y = GameConstants.boxHeight - orbs[i].radius
                    orbs[i].vy *= -GameConstants.restitution
                    orbs[i].vx *= GameConstants.friction
                    orbs[i].armed = true
                    let targetAng = orbs[i].vx / max(orbs[i].radius, 12.0)
                    orbs[i].angVel += (targetAng - orbs[i].angVel) * 0.15
                    if imp > 95.0 {
                        orbs[i].squash = min(0.26, imp / 1300.0)
                        if imp > maxImpact { maxImpact = imp; maxImpactLvl = orbs[i].level }
                    }
                }
            }

            let count = orbs.count
            for i in 0..<count where !orbs[i].dead {
                for j in (i + 1)..<count where !orbs[j].dead {
                    let dx = orbs[j].x - orbs[i].x
                    let dy = orbs[j].y - orbs[i].y
                    let dist2 = dx * dx + dy * dy
                    let rSum = orbs[i].radius + orbs[j].radius

                    if dist2 < rSum * rSum {
                        var dist = sqrt(dist2)
                        if dist == 0 { dist = 0.1 }

                        orbs[i].armed = true
                        orbs[j].armed = true

                        if orbs[i].level == orbs[j].level {
                            orbs[i].dead = true
                            orbs[j].dead = true
                            merges.append(
                                MergeEvent(
                                    x: (orbs[i].x + orbs[j].x) * 0.5,
                                    y: (orbs[i].y + orbs[j].y) * 0.5,
                                    nextLevel: orbs[i].level + 1,
                                    v1x: orbs[i].vx,
                                    v1y: orbs[i].vy,
                                    v2x: orbs[j].vx,
                                    v2y: orbs[j].vy
                                )
                            )
                            continue
                        }

                        let nx = dx / dist
                        let ny = dy / dist
                        let overlap = rSum - dist
                        let totalM = orbs[i].mass + orbs[j].mass
                        let ratioI = orbs[j].mass / totalM
                        let ratioJ = orbs[i].mass / totalM

                        orbs[i].x -= nx * overlap * ratioI
                        orbs[i].y -= ny * overlap * ratioI
                        orbs[j].x += nx * overlap * ratioJ
                        orbs[j].y += ny * overlap * ratioJ

                        let relVx = orbs[j].vx - orbs[i].vx
                        let relVy = orbs[j].vy - orbs[i].vy
                        let vn = relVx * nx + relVy * ny

                        if vn < 0 {
                            let invM = (1.0 / orbs[i].mass) + (1.0 / orbs[j].mass)
                            let jImp = -(1.0 + GameConstants.restitution) * vn / invM
                            let impX = nx * jImp
                            let impY = ny * jImp

                            orbs[i].vx -= impX / orbs[i].mass
                            orbs[i].vy -= impY / orbs[i].mass
                            orbs[j].vx += impX / orbs[j].mass
                            orbs[j].vy += impY / orbs[j].mass

                            let vt = relVx * (-ny) + relVy * nx
                            orbs[i].angVel += (vt / max(orbs[i].radius, 12.0)) * 0.08
                            orbs[j].angVel -= (vt / max(orbs[j].radius, 12.0)) * 0.08

                            let imp = abs(vn)
                            if imp > 85.0 {
                                let sq = min(0.22, imp / 1450.0)
                                orbs[i].squash = max(orbs[i].squash, sq)
                                orbs[j].squash = max(orbs[j].squash, sq)
                                if imp > maxImpact {
                                    maxImpact = imp
                                    maxImpactLvl = max(orbs[i].level, orbs[j].level)
                                }
                            }
                        }
                    }
                }
            }
        }

        if maxImpact > 85.0 {
            callbacks.onCollision?(maxImpact, maxImpactLvl)
        }

        orbs.removeAll { $0.dead }

        if !merges.isEmpty {
            for m in merges {
                combo += 1
                comboTimer = 1.15
                let pts = m.nextLevel * m.nextLevel * 10 * combo
                score += pts

                let mCol = GameConstants.levelColors[min(m.nextLevel - 1, 9)]
                spawnParticles(x: m.x, y: m.y, color: mCol, count: 18 + m.nextLevel * 3, speedScale: 1.0 + Double(m.nextLevel) * 0.06)
                spawnShockwave(x: m.x, y: m.y, maxR: GameConstants.levelRadii[min(m.nextLevel, 9)] * 2.5 + 40.0, color: mCol, life: 0.42 + Double(m.nextLevel) * 0.03)
                let label = "+\(pts)\(combo > 1 ? " (x\(combo))" : "")"
                floatingTexts.append(FloatingText(x: m.x, y: m.y, text: label, color: mCol, life: 1.0, maxLife: 1.0))

                if m.nextLevel >= 6 || combo >= 3 { hitstopTimer = max(hitstopTimer, 0.038) }
                if m.nextLevel >= 7 {
                    screenShake += Double(m.nextLevel - 6) * 4.5
                    callbacks.onHighTierMerge?(m.nextLevel + 1)
                }

                if m.nextLevel < 10 {
                    if m.nextLevel > maxTierReached { maxTierReached = m.nextLevel }
                    callbacks.onMerge?(m.nextLevel, combo)
                    let r = GameConstants.levelRadii[m.nextLevel]
                    orbs.append(
                        Orb(
                            x: m.x,
                            y: m.y,
                            vx: (m.v1x + m.v2x) * 0.5,
                            vy: (m.v1y + m.v2y) * 0.5 - 220.0,
                            level: m.nextLevel,
                            radius: r,
                            mass: r * r,
                            armed: true,
                            scaleAnim: 0.25,
                            angVel: Double.random(in: -20...20) * 0.08,
                            squash: 0.28,
                            flash: 0.95
                        )
                    )
                } else {
                    maxTierReached = 9
                    callbacks.onSupernova?()
                    hitstopTimer = 0.065
                    screenShake += 22.0
                    score += 10000
                    floatingTexts.append(FloatingText(x: m.x, y: m.y, text: "SUPERNOVA! +10000", color: .white, life: 1.2, maxLife: 1.2))
                    spawnParticles(x: m.x, y: m.y, color: .white, count: 64, speedScale: 1.6)
                    spawnShockwave(x: m.x, y: m.y, maxR: 380.0, color: GameConstants.neonCyan, life: 0.75)
                }
            }

            if score > activeHighScore {
                activeHighScore = score
                callbacks.onHighScore?(isDailyMode, score)
            }
            callbacks.onBoardChanged?()
        }
    }

    private func spawnParticles(x: Double, y: Double, color: Color, count: Int, speedScale: Double) {
        for _ in 0..<count {
            let ang = Double.random(in: 0..<(Double.pi * 2))
            let spd = Double.random(in: 70...260) * speedScale
            let life = Double.random(in: 0.45...0.95)
            particles.append(
                Particle(
                    x: x, y: y,
                    vx: cos(ang) * spd, vy: sin(ang) * spd,
                    color: color, life: life, maxLife: life,
                    radius: Double.random(in: 3...7)
                )
            )
        }
    }

    private func spawnShockwave(x: Double, y: Double, maxR: Double, color: Color, life: Double) {
        shockwaves.append(Shockwave(x: x, y: y, radius: 12.0, maxRadius: maxR, color: color, life: life, maxLife: life))
    }

    func serializeBoard() -> String {
        var out = "\(activeDaySeed)|\(score)|\(currentLevel)|\(nextLevel)|\(holdLevel)|"
        out += "\(queuedAfterNext)|\(maxTierReached)|"
        out += "\(rng.state[0])|\(rng.state[1])|\(rng.state[2])|\(rng.state[3])|\(orbs.count)|"
        for c in orbs where !c.dead {
            out += String(format: "%.2f,%.2f,%.2f,%.2f,%d,%.3f,%.3f,%d;", c.x, c.y, c.vx, c.vy, c.level, c.angle, c.angVel, c.armed ? 1 : 0)
        }
        return out
    }

    @discardableResult
    func deserializeBoard(_ raw: String) -> Bool {
        let parts = raw.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard parts.count >= 13 else { return false }
        let savedDay = Int(parts[0]) ?? 0
        if isDailyMode && savedDay != activeDaySeed { return false }

        let savedCount = Int(parts[11]) ?? 0
        guard savedCount > 0 && savedCount <= 120 else { return false }

        var loaded: [Orb] = []
        for entry in parts[12].split(separator: ";") where !entry.isEmpty {
            let f = entry.split(separator: ",").map(String.init)
            guard f.count == 8,
                  let rx = Double(f[0]), let ry = Double(f[1]),
                  let vx = Double(f[2]), let vy = Double(f[3]),
                  let lvl = Int(f[4]), let ang = Double(f[5]),
                  let angV = Double(f[6]), let armedInt = Int(f[7]),
                  (0..<10).contains(lvl) else { continue }
            let r = GameConstants.levelRadii[lvl]
            loaded.append(
                Orb(
                    x: rx, y: ry, vx: vx, vy: vy,
                    level: lvl, radius: r, mass: r * r,
                    armed: armedInt != 0, scaleAnim: 1.0,
                    angle: ang, angVel: angV
                )
            )
        }
        guard !loaded.isEmpty else { return false }

        orbs = loaded
        score = max(0, Int(parts[1]) ?? 0)
        currentLevel = min(max(Int(parts[2]) ?? 0, 0), 4)
        nextLevel = min(max(Int(parts[3]) ?? 0, 0), 4)
        let h = Int(parts[4]) ?? -1
        holdLevel = (h < -1 || h > 4) ? -1 : h
        let q = Int(parts[5]) ?? -1
        queuedAfterNext = (q < -1 || q > 4) ? -1 : q
        maxTierReached = min(max(Int(parts[6]) ?? 0, 0), 9)
        for i in 0..<4 {
            rng.state[i] = UInt32(parts[7 + i]) ?? 0
        }
        phase = .playing
        return true
    }
}
