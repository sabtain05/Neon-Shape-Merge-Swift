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
