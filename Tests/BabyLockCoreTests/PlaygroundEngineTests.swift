import BabyLockCore
import CoreGraphics
import XCTest

final class PlaygroundEngineTests: XCTestCase {
    private let screenSize = CGSize(width: 1440, height: 900)

    @MainActor
    func testKeyPressSpawnsItemRingAndSparkles() {
        let engine = PlaygroundEngine()
        engine.spawnKeyPress(character: "a", in: screenSize, mode: .abc123, theme: .aurora, reducedMotion: false)

        XCTAssertEqual(engine.items.count, 1)
        XCTAssertEqual(engine.rings.count, 2)
        XCTAssertGreaterThan(engine.sparkles.count, 0)

        if case let .letter(character, companion)? = engine.items.first?.visual {
            XCTAssertEqual(character, "A")
            XCTAssertEqual(companion, "🍎")
        } else {
            XCTFail("Expected letter with companion emoji in ABC & 123 mode")
        }
    }

    @MainActor
    func testParticleCountsRemainBoundedUnderHeavySmashing() {
        let engine = PlaygroundEngine()
        for _ in 0..<250 {
            engine.spawnKeyPress(character: "x", in: screenSize, mode: .magicMix, theme: .candyPop, reducedMotion: false)
        }

        XCTAssertLessThanOrEqual(engine.items.count, PlaygroundEngine.maxItems)
        XCTAssertLessThanOrEqual(engine.rings.count, PlaygroundEngine.maxRings)
        XCTAssertLessThanOrEqual(engine.sparkles.count, PlaygroundEngine.maxSparkles)
    }

    @MainActor
    func testStepAdvancesAndExpiresParticlesCleanly() {
        let engine = PlaygroundEngine()
        engine.spawnKeyPress(character: "7", in: screenSize, mode: .abc123, theme: .meadow, reducedMotion: false)
        let initialY = engine.items.first?.y ?? 0

        engine.step(dt: 0.5, in: screenSize, mode: .abc123, theme: .meadow, reducedMotion: false, ambientEnabled: false)
        let movedY = engine.items.first?.y ?? initialY
        // In SwiftUI Canvas coordinates (origin top-left), rising items move toward smaller Y values.
        XCTAssertLessThan(movedY, initialY)

        // Advance past maximum lifetime so all transient elements expire.
        for _ in 0..<10 {
            engine.step(dt: 0.5, in: screenSize, mode: .abc123, theme: .meadow, reducedMotion: false, ambientEnabled: false)
        }
        XCTAssertTrue(engine.items.isEmpty)
        XCTAssertTrue(engine.rings.isEmpty)
        XCTAssertTrue(engine.sparkles.isEmpty)
    }

    @MainActor
    func testPointerTrailSpawnsSparkles() {
        let engine = PlaygroundEngine()
        engine.spawnPointerTrail(at: CGPoint(x: 200, y: 200), theme: .starryNight, reducedMotion: false)
        engine.spawnPointerTrail(at: CGPoint(x: 280, y: 240), theme: .starryNight, reducedMotion: false)
        XCTAssertGreaterThan(engine.sparkles.count, 0)
    }

    func testThemeGradientInterpolationReturnsValidRGBBounds() {
        for theme in PlaygroundTheme.allCases {
            for t in stride(from: 0.0, through: 30.0, by: 2.5) {
                let (c1, c2) = theme.gradient(at: t)
                for channel in [c1.red, c1.green, c1.blue, c2.red, c2.green, c2.blue] {
                    XCTAssertGreaterThanOrEqual(channel, 0.0)
                    XCTAssertLessThanOrEqual(channel, 1.0)
                }
            }
        }
    }
}
