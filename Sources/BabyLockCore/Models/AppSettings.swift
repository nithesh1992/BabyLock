import CoreGraphics
import Foundation
import Observation

/// Persisted user preferences backed by `UserDefaults` and tracked via Swift's `@Observable`.
@MainActor
@Observable
public final class AppSettings {
    public static let volumeRange: ClosedRange<Double> = 0.05...0.70
    public static let defaultVolume: Double = 0.35

    private enum Key {
        static let legacyScreen = "screen"
        static let legacySound = "sound"
        static let selectedDisplayID = "babylock.selectedDisplayID"
        static let selectedDisplayName = "babylock.selectedDisplayName"
        static let theme = "babylock.theme"
        static let mode = "babylock.mode"
        static let soundStyle = "babylock.soundStyle"
        static let soundVolume = "babylock.soundVolume"
        static let speakLetters = "babylock.speakLetters"
        static let ambientAnimations = "babylock.ambientAnimations"
        static let pointerSparkles = "babylock.pointerSparkles"
        static let showUnlockHint = "babylock.showUnlockHint"
        static let reducedIntensity = "babylock.reducedIntensity"
    }

    @ObservationIgnored private let defaults: UserDefaults

    public var selectedDisplayID: CGDirectDisplayID? {
        didSet {
            if let id = selectedDisplayID {
                defaults.set(Int(id), forKey: Key.selectedDisplayID)
            } else {
                defaults.removeObject(forKey: Key.selectedDisplayID)
            }
        }
    }

    public var selectedDisplayName: String? {
        didSet {
            defaults.set(selectedDisplayName, forKey: Key.selectedDisplayName)
            defaults.set(selectedDisplayName, forKey: Key.legacyScreen)
        }
    }

    public var theme: PlaygroundTheme {
        didSet { defaults.set(theme.rawValue, forKey: Key.theme) }
    }

    public var mode: PlaygroundMode {
        didSet { defaults.set(mode.rawValue, forKey: Key.mode) }
    }

    public var soundStyle: SoundStyle {
        didSet {
            defaults.set(soundStyle.rawValue, forKey: Key.soundStyle)
            defaults.set(soundStyle.isAudible, forKey: Key.legacySound)
        }
    }

    public var soundVolume: Double {
        didSet {
            let clamped = min(max(soundVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound)
            if clamped != soundVolume {
                soundVolume = clamped
                return
            }
            defaults.set(clamped, forKey: Key.soundVolume)
        }
    }

    public var speakLetters: Bool {
        didSet { defaults.set(speakLetters, forKey: Key.speakLetters) }
    }

    public var ambientAnimations: Bool {
        didSet { defaults.set(ambientAnimations, forKey: Key.ambientAnimations) }
    }

    public var pointerSparkles: Bool {
        didSet { defaults.set(pointerSparkles, forKey: Key.pointerSparkles) }
    }

    public var showUnlockHint: Bool {
        didSet { defaults.set(showUnlockHint, forKey: Key.showUnlockHint) }
    }

    public var reducedIntensity: Bool {
        didSet { defaults.set(reducedIntensity, forKey: Key.reducedIntensity) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if let storedID = defaults.object(forKey: Key.selectedDisplayID) as? Int, storedID > 0 {
            self.selectedDisplayID = CGDirectDisplayID(storedID)
        } else {
            self.selectedDisplayID = nil
        }

        self.selectedDisplayName =
            defaults.string(forKey: Key.selectedDisplayName) ?? defaults.string(forKey: Key.legacyScreen)

        self.theme = defaults.string(forKey: Key.theme).flatMap(PlaygroundTheme.init(rawValue:)) ?? .aurora
        self.mode = defaults.string(forKey: Key.mode).flatMap(PlaygroundMode.init(rawValue:)) ?? .magicMix

        if let rawSound = defaults.string(forKey: Key.soundStyle), let parsed = SoundStyle(rawValue: rawSound) {
            self.soundStyle = parsed
        } else if let legacySound = defaults.object(forKey: Key.legacySound) as? Bool {
            self.soundStyle = legacySound ? .chimes : .silent
        } else {
            self.soundStyle = .chimes
        }

        if let storedVolume = defaults.object(forKey: Key.soundVolume) as? Double {
            self.soundVolume = min(max(storedVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound)
        } else {
            self.soundVolume = Self.defaultVolume
        }

        self.speakLetters = defaults.object(forKey: Key.speakLetters) as? Bool ?? false
        self.ambientAnimations = defaults.object(forKey: Key.ambientAnimations) as? Bool ?? true
        self.pointerSparkles = defaults.object(forKey: Key.pointerSparkles) as? Bool ?? true
        self.showUnlockHint = defaults.object(forKey: Key.showUnlockHint) as? Bool ?? true
        self.reducedIntensity = defaults.object(forKey: Key.reducedIntensity) as? Bool ?? false
    }

    public func selectDisplay(_ display: DisplayInfo) {
        selectedDisplayID = display.id
        selectedDisplayName = display.displayName
    }

    public func resetToDefaults() {
        theme = .aurora
        mode = .magicMix
        soundStyle = .chimes
        soundVolume = Self.defaultVolume
        speakLetters = false
        ambientAnimations = true
        pointerSparkles = true
        showUnlockHint = true
        reducedIntensity = false
    }
}
