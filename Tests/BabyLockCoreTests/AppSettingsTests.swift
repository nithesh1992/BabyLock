import BabyLockCore
import Foundation
import XCTest

final class AppSettingsTests: XCTestCase {
    private func makeIsolatedDefaults() -> (UserDefaults, () -> Void) {
        let suiteName = "com.nithesh.babylock.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        return (defaults, { defaults.removePersistentDomain(forName: suiteName) })
    }

    @MainActor
    func testDefaultsAndPersistenceRoundTrip() {
        let (defaults, cleanup) = makeIsolatedDefaults()
        defer { cleanup() }

        let settings = AppSettings(defaults: defaults)
        XCTAssertEqual(settings.theme, .aurora)
        XCTAssertEqual(settings.mode, .magicMix)
        XCTAssertEqual(settings.soundStyle, .chimes)
        XCTAssertEqual(settings.soundVolume, AppSettings.defaultVolume, accuracy: 0.001)
        XCTAssertFalse(settings.speakLetters)
        XCTAssertTrue(settings.ambientAnimations)

        settings.theme = .starryNight
        settings.mode = .abc123
        settings.soundStyle = .systemPops
        settings.soundVolume = 0.55
        settings.speakLetters = true
        settings.reducedIntensity = true

        let reloaded = AppSettings(defaults: defaults)
        XCTAssertEqual(reloaded.theme, .starryNight)
        XCTAssertEqual(reloaded.mode, .abc123)
        XCTAssertEqual(reloaded.soundStyle, .systemPops)
        XCTAssertEqual(reloaded.soundVolume, 0.55, accuracy: 0.001)
        XCTAssertTrue(reloaded.speakLetters)
        XCTAssertTrue(reloaded.reducedIntensity)
    }

    @MainActor
    func testVolumeIsClampedToEarSafeRange() {
        let (defaults, cleanup) = makeIsolatedDefaults()
        defer { cleanup() }

        let settings = AppSettings(defaults: defaults)
        settings.soundVolume = 5.0
        XCTAssertEqual(settings.soundVolume, AppSettings.volumeRange.upperBound, accuracy: 0.001)

        settings.soundVolume = -1.0
        XCTAssertEqual(settings.soundVolume, AppSettings.volumeRange.lowerBound, accuracy: 0.001)
    }

    @MainActor
    func testMigratesLegacyV1UserDefaultsKeys() {
        let (defaults, cleanup) = makeIsolatedDefaults()
        defer { cleanup() }

        defaults.set("Studio Display", forKey: "screen")
        defaults.set(false, forKey: "sound")

        let settings = AppSettings(defaults: defaults)
        XCTAssertEqual(settings.selectedDisplayName, "Studio Display")
        XCTAssertEqual(settings.soundStyle, .silent)
    }

    @MainActor
    func testResetToDefaultsRestoresInitialPreferences() {
        let (defaults, cleanup) = makeIsolatedDefaults()
        defer { cleanup() }

        let settings = AppSettings(defaults: defaults)
        settings.theme = .candyPop
        settings.mode = .bubbles
        settings.soundStyle = .silent
        settings.speakLetters = true
        settings.resetToDefaults()

        XCTAssertEqual(settings.theme, .aurora)
        XCTAssertEqual(settings.mode, .magicMix)
        XCTAssertEqual(settings.soundStyle, .chimes)
        XCTAssertFalse(settings.speakLetters)
    }
}
