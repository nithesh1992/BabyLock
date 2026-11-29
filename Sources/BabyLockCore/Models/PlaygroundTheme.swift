import Foundation

/// Platform-independent sRGB color value for pure domain models and deterministic interpolation.
public struct PaletteColor: Sendable, Hashable, Codable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public init(hex: UInt32) {
        self.red = Double((hex >> 16) & 0xFF) / 255.0
        self.green = Double((hex >> 8) & 0xFF) / 255.0
        self.blue = Double(hex & 0xFF) / 255.0
    }

    public func interpolated(to other: PaletteColor, amount: Double) -> PaletteColor {
        let t = min(max(amount, 0), 1)
        return PaletteColor(
            red: red + (other.red - red) * t,
            green: green + (other.green - green) * t,
            blue: blue + (other.blue - blue) * t
        )
    }
}

/// Visual themes for the full-screen toddler playground.
public enum PlaygroundTheme: String, CaseIterable, Identifiable, Sendable, Codable {
    case aurora
    case meadow
    case starryNight
    case candyPop

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .aurora: return "Aurora"
        case .meadow: return "Meadow"
        case .starryNight: return "Starry"
        case .candyPop: return "Candy"
        }
    }

    public var fullName: String {
        switch self {
        case .aurora: return "Aurora Dream"
        case .meadow: return "Sunny Meadow"
        case .starryNight: return "Starry Night"
        case .candyPop: return "Candy Pop"
        }
    }

    public var subtitle: String {
        switch self {
        case .aurora: return "Shifting indigo, violet, and coral sky"
        case .meadow: return "Bright sky blue, mint, and warm sunshine"
        case .starryNight: return "Calm twilight indigo with twinkling stars"
        case .candyPop: return "Playful pink, tangerine, and lilac glow"
        }
    }

    public var hasTwinklingStars: Bool {
        self == .starryNight
    }

    /// Preview swatch gradient pair for theme picker UI.
    public var previewColors: (PaletteColor, PaletteColor) {
        gradientCycles[0]
    }

    /// Multi-phase gradient pairs cycled continuously over time.
    public var gradientCycles: [(PaletteColor, PaletteColor)] {
        switch self {
        case .aurora:
            return [
                (PaletteColor(hex: 0x4B4DED), PaletteColor(hex: 0x9B5CF6)),
                (PaletteColor(hex: 0x1FB6C9), PaletteColor(hex: 0x4F7DF3)),
                (PaletteColor(hex: 0xF05D9B), PaletteColor(hex: 0xF59656))
            ]
        case .meadow:
            return [
                (PaletteColor(hex: 0x38B6FF), PaletteColor(hex: 0x5CE1B8)),
                (PaletteColor(hex: 0x4DD599), PaletteColor(hex: 0xFFE066)),
                (PaletteColor(hex: 0x52C7F2), PaletteColor(hex: 0x80ED99))
            ]
        case .starryNight:
            return [
                (PaletteColor(hex: 0x10173B), PaletteColor(hex: 0x2B2361)),
                (PaletteColor(hex: 0x14224A), PaletteColor(hex: 0x3E2F78)),
                (PaletteColor(hex: 0x1B1A42), PaletteColor(hex: 0x4B2B63))
            ]
        case .candyPop:
            return [
                (PaletteColor(hex: 0xFF6B9D), PaletteColor(hex: 0xFFAD60)),
                (PaletteColor(hex: 0xB975F8), PaletteColor(hex: 0xFF7EB3)),
                (PaletteColor(hex: 0xFF8FA3), PaletteColor(hex: 0xFFD166))
            ]
        }
    }

    /// Soft ambient bokeh orb colors layered over the gradient.
    public var orbColors: [PaletteColor] {
        switch self {
        case .aurora:
            return [PaletteColor(hex: 0xFF9DE2), PaletteColor(hex: 0x7CF0C8), PaletteColor(hex: 0xFFE066)]
        case .meadow:
            return [PaletteColor(hex: 0xFFF3B0), PaletteColor(hex: 0xFFFFFF), PaletteColor(hex: 0xA8F9E2)]
        case .starryNight:
            return [PaletteColor(hex: 0x8EA8FF), PaletteColor(hex: 0xFFE699), PaletteColor(hex: 0xC69CFF)]
        case .candyPop:
            return [PaletteColor(hex: 0xFFF099), PaletteColor(hex: 0xFFFFFF), PaletteColor(hex: 0x99F3FF)]
        }
    }

    /// Vivid high-contrast colors used for letters, ripples, and sparkles.
    public var particlePalette: [PaletteColor] {
        switch self {
        case .aurora:
            return [
                PaletteColor(hex: 0xFFF066), PaletteColor(hex: 0x7CF0C8), PaletteColor(hex: 0xFFFFFF),
                PaletteColor(hex: 0xFFB8E2), PaletteColor(hex: 0x94D8FF), PaletteColor(hex: 0xFFD08A)
            ]
        case .meadow:
            return [
                PaletteColor(hex: 0xFFFFFF), PaletteColor(hex: 0xFF6B8B), PaletteColor(hex: 0x5B5BF0),
                PaletteColor(hex: 0xFF9F1C), PaletteColor(hex: 0xFFF3B0), PaletteColor(hex: 0xE64980)
            ]
        case .starryNight:
            return [
                PaletteColor(hex: 0xFFE66D), PaletteColor(hex: 0x7CE8FF), PaletteColor(hex: 0xFF9EE2),
                PaletteColor(hex: 0xA8F9C6), PaletteColor(hex: 0xFFFFFF), PaletteColor(hex: 0xC4A7FF)
            ]
        case .candyPop:
            return [
                PaletteColor(hex: 0xFFFFFF), PaletteColor(hex: 0xFFF176), PaletteColor(hex: 0x7CE8FF),
                PaletteColor(hex: 0xA7FFEB), PaletteColor(hex: 0xFFE0F0), PaletteColor(hex: 0x7C4DFF)
            ]
        }
    }

    /// Computes a smoothly cycling gradient pair for a normalized time phase (seconds).
    public func gradient(at elapsedSeconds: Double, cycleDuration: Double = 24.0) -> (PaletteColor, PaletteColor) {
        let cycles = gradientCycles
        guard cycles.count > 1, cycleDuration > 0 else {
            return cycles.first ?? (PaletteColor(hex: 0x4B4DED), PaletteColor(hex: 0x9B5CF6))
        }
        let normalized = (elapsedSeconds.truncatingRemainder(dividingBy: cycleDuration) + cycleDuration)
            .truncatingRemainder(dividingBy: cycleDuration) / cycleDuration
        let scaled = normalized * Double(cycles.count)
        let index = Int(scaled) % cycles.count
        let nextIndex = (index + 1) % cycles.count
        let localT = scaled - floor(scaled)
        // Smoothstep easing for gentle visual transitions between color stops.
        let smoothT = localT * localT * (3 - 2 * localT)
        let current = cycles[index]
        let next = cycles[nextIndex]
        return (
            current.0.interpolated(to: next.0, amount: smoothT),
            current.1.interpolated(to: next.1, amount: smoothT)
        )
    }
}
