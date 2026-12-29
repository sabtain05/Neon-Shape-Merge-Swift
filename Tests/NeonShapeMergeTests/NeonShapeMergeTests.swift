import XCTest
@testable import NeonShapeMerge

final class NeonShapeMergeTests: XCTestCase {
    func testXoshiro128Determinism() {
        var a = Xoshiro128()
        var b = Xoshiro128()
        a.seed(UInt32(20261229) ^ 0x51A7F3C1)
        b.seed(UInt32(20261229) ^ 0x51A7F3C1)
        for _ in 0..<20 {
            XCTAssertEqual(a.nextInt(in: 0...4), b.nextInt(in: 0...4))
        }
    }

    @MainActor
    func testPhysicsEngineMergeAndCombo() {
        let engine = PhysicsEngine()
        engine.reset()
        let r = GameConstants.levelRadii[0]
        engine.orbs = [
            Orb(x: 300, y: 600, level: 0, radius: r, mass: r * r, armed: true, scaleAnim: 1.0),
            Orb(x: 310, y: 600, level: 0, radius: r, mass: r * r, armed: true, scaleAnim: 1.0)
        ]

        engine.stepPhysics(dt: GameConstants.fixedDt)
        XCTAssertEqual(engine.orbs.count, 1)
        XCTAssertEqual(engine.orbs.first?.level, 1)
        XCTAssertEqual(engine.score, 10)
        XCTAssertEqual(engine.combo, 1)
    }

    @MainActor
    func testSupernovaOnTier9Merge() {
        var supernovaTriggered = false
        let engine = PhysicsEngine(
            callbacks: EngineCallbacks(onSupernova: { supernovaTriggered = true })
        )
        engine.reset()
        let r = GameConstants.levelRadii[9]
        engine.orbs = [
            Orb(x: 280, y: 500, level: 9, radius: r, mass: r * r, armed: true),
            Orb(x: 320, y: 500, level: 9, radius: r, mass: r * r, armed: true)
        ]

        engine.stepPhysics(dt: GameConstants.fixedDt)
        XCTAssertTrue(supernovaTriggered)
        XCTAssertTrue(engine.orbs.isEmpty)
        XCTAssertEqual(engine.score, 11000)
    }

    @MainActor
    func testHoldSwapQueuePreservation() {
        let engine = PhysicsEngine()
        engine.reset()
        engine.currentLevel = 2
        engine.nextLevel = 4

        engine.doHoldSwap()
        XCTAssertEqual(engine.holdLevel, 2)
        XCTAssertEqual(engine.currentLevel, 4)

        let third = engine.nextLevel
        engine.doHoldSwap()
        XCTAssertEqual(engine.holdLevel, -1)
        XCTAssertEqual(engine.currentLevel, 2)
        XCTAssertEqual(engine.nextLevel, 4)
        XCTAssertEqual(engine.queuedAfterNext, third)
    }

    @MainActor
    func testBoardSerializationRoundTrip() {
        let engine = PhysicsEngine()
        engine.reset()
        engine.score = 1240
        engine.holdLevel = 3
        let r = GameConstants.levelRadii[2]
        engine.orbs = [
            Orb(x: 220, y: 540, vx: 12, vy: -40, level: 2, radius: r, mass: r * r, armed: true, scaleAnim: 1.0)
        ]
        let raw = engine.serializeBoard()

        let restored = PhysicsEngine()
        XCTAssertTrue(restored.deserializeBoard(raw))
        XCTAssertEqual(restored.score, 1240)
        XCTAssertEqual(restored.holdLevel, 3)
        XCTAssertEqual(restored.orbs.count, 1)
        XCTAssertEqual(restored.orbs.first?.level, 2)
    }

    func testLeaderboardParsingAndSorting() {
        let entries = NetworkService.parseBoardData([
            "a": ["name": "PlayerA", "score": 1200],
            "b": ["name": "Sabtain05", "score": 18420],
            "c": ["name": "Invalid", "score": 9_999_999]
        ])
        XCTAssertEqual(entries.count, 2)
        XCTAssertEqual(entries.first?.name, "Sabtain05")
        XCTAssertEqual(entries.first?.score, 18420)
    }
}
