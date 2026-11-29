import CoreGraphics
import Foundation

/// Vector shape kinds drawn directly in `Shapes & Bubbles` mode.
public enum BubbleShapeKind: CaseIterable, Sendable {
    case bubble
    case star
    case heart
    case diamond
}

/// Visual payload for a floating playground item.
public enum FloatingVisual: Sendable {
    case emoji(String)
    case letter(character: String, companionEmoji: String?)
    case shape(BubbleShapeKind)
}

/// A rising, gently wobbling visual element spawned by keypresses, clicks, or idle ambiance.
public struct FloatingItem: Identifiable, Sendable {
    public let id: UUID
    public let visual: FloatingVisual
    public var x: CGFloat
    public var y: CGFloat
    public var vx: CGFloat
    public var vy: CGFloat
    public let baseSize: CGFloat
    public var rotation: Double
    public let angularVelocity: Double
    public let wobblePhase: Double
    public let wobbleAmplitude: CGFloat
    public let color: PaletteColor
    public var age: TimeInterval
    public let lifetime: TimeInterval
    public let isBig: Bool

    public var progress: Double {
        guard lifetime > 0 else { return 1 }
        return min(max(age / lifetime, 0), 1)
    }

    /// Elastic pop-in scale for foreground spawns, gentle grow-in for ambient floats.
    public var scale: CGFloat {
        let p = progress
        if isBig {
            if p < 0.14 {
                let t = p / 0.14
                return CGFloat(0.2 + 1.12 * (1 - pow(1 - t, 3)))
            } else if p < 0.28 {
                let t = (p - 0.14) / 0.14
                return CGFloat(1.32 - 0.32 * t)
            } else if p > 0.85 {
                let t = (p - 0.85) / 0.15
                return CGFloat(1.0 - 0.15 * t)
            }
            return 1.0
        } else {
            return CGFloat(0.75 + 0.25 * min(p / 0.25, 1.0))
        }
    }

    public var opacity: Double {
        let p = progress
        let peak = isBig ? 1.0 : 0.72
        if p < 0.1 {
            return peak * (p / 0.1)
        } else if p > 0.65 {
            return peak * max(0, 1.0 - (p - 0.65) / 0.35)
        }
        return peak
    }
}

/// An expanding translucent ripple ring spawned at each key/click origin.
public struct RippleRing: Identifiable, Sendable {
    public let id: UUID
    public let x: CGFloat
    public let y: CGFloat
    public let startRadius: CGFloat
    public let endRadius: CGFloat
    public let lineWidth: CGFloat
    public let color: PaletteColor
    public var age: TimeInterval
    public let lifetime: TimeInterval

    public var progress: Double {
        guard lifetime > 0 else { return 1 }
        return min(max(age / lifetime, 0), 1)
    }

    public var currentRadius: CGFloat {
        let eased = 1 - pow(1 - progress, 3)
        return startRadius + (endRadius - startRadius) * CGFloat(eased)
    }

    public var opacity: Double {
        0.85 * pow(1 - progress, 1.6)
    }
}

/// Tiny celebratory confetti/star particles sprayed on bursts and pointer drags.
public struct SparkleParticle: Identifiable, Sendable {
    public let id: UUID
    public var x: CGFloat
    public var y: CGFloat
    public var vx: CGFloat
    public var vy: CGFloat
    public let size: CGFloat
    public var rotation: Double
    public let angularVelocity: Double
    public let color: PaletteColor
    public let isStar: Bool
    public var age: TimeInterval
    public let lifetime: TimeInterval

    public var progress: Double {
        guard lifetime > 0 else { return 1 }
        return min(max(age / lifetime, 0), 1)
    }

    public var opacity: Double {
        max(0, 1 - pow(progress, 1.4))
    }

    public var scale: CGFloat {
        CGFloat(max(0.2, 1 - 0.55 * progress))
    }
}

/// Soft background bokeh orbs that drift continuously across the gradient canvas.
public struct AmbientOrb: Identifiable, Sendable {
    public let id: UUID
    public let baseX: Double
    public let baseY: Double
    public let radiusFactor: Double
    public let driftSpeedX: Double
    public let driftSpeedY: Double
    public let phase: Double
    public let colorIndex: Int
}

/// Twinkling background star used in Starry Night mode.
public struct TwinklingStar: Identifiable, Sendable {
    public let id: UUID
    public let normalizedX: Double
    public let normalizedY: Double
    public let radius: CGFloat
    public let phase: Double
    public let speed: Double
}

/// High-frequency simulation engine for the SwiftUI `Canvas` playground.
/// Deliberately NOT `@Observable` so 60/120Hz frame ticks never trigger SwiftUI view tree diffing.
@MainActor
public final class PlaygroundEngine {
    public static let maxItems = 90
    public static let maxRings = 40
    public static let maxSparkles = 180

    public private(set) var items: [FloatingItem] = []
    public private(set) var rings: [RippleRing] = []
    public private(set) var sparkles: [SparkleParticle] = []
    public private(set) var orbs: [AmbientOrb] = []
    public private(set) var stars: [TwinklingStar] = []
    public private(set) var elapsedTime: TimeInterval = 0

    private var lastTickDate: Date?
    private var ambientSpawnAccumulator: TimeInterval = 0
    private var lastTrailPoint: CGPoint?
    private var lastTrailTimestamp: TimeInterval = -1

    public init() {
        seedBackdropElements()
    }

    /// Resets transient particles when starting or stopping a lock session.
    public func reset() {
        items.removeAll(keepingCapacity: true)
        rings.removeAll(keepingCapacity: true)
        sparkles.removeAll(keepingCapacity: true)
        elapsedTime = 0
        lastTickDate = nil
        ambientSpawnAccumulator = 0
        lastTrailPoint = nil
        lastTrailTimestamp = -1
    }

    /// Advances simulation using a wall-clock `TimelineView` timestamp.
    public func advance(
        to date: Date,
        in bounds: CGSize,
        mode: PlaygroundMode,
        theme: PlaygroundTheme,
        reducedMotion: Bool,
        ambientEnabled: Bool
    ) {
        let dt: TimeInterval
        if let last = lastTickDate {
            dt = min(max(date.timeIntervalSince(last), 0), 1.0 / 15.0)
        } else {
            dt = 0
        }
        lastTickDate = date
        step(
            dt: dt,
            in: bounds,
            mode: mode,
            theme: theme,
            reducedMotion: reducedMotion,
            ambientEnabled: ambientEnabled
        )
    }

    /// Pure deterministic step function for both live rendering and unit tests.
    public func step(
        dt: TimeInterval,
        in bounds: CGSize,
        mode: PlaygroundMode,
        theme: PlaygroundTheme,
        reducedMotion: Bool,
        ambientEnabled: Bool
    ) {
        guard dt >= 0 else { return }
        elapsedTime += dt

        let motionFactor: CGFloat = reducedMotion ? 0.45 : 1.0

        // Update floating items (Canvas origin is top-left, so negative vy rises upward).
        for index in items.indices {
            items[index].age += dt
            let wobble = sin(items[index].age * 2.6 + items[index].wobblePhase) * Double(items[index].wobbleAmplitude)
            items[index].x += (items[index].vx + CGFloat(wobble)) * CGFloat(dt) * motionFactor
            items[index].y += items[index].vy * CGFloat(dt) * motionFactor
            items[index].rotation += items[index].angularVelocity * dt * Double(motionFactor)
        }
        items.removeAll { $0.age >= $0.lifetime }

        // Update ripple rings.
        for index in rings.indices {
            rings[index].age += dt
        }
        rings.removeAll { $0.age >= $0.lifetime }

        // Update sparkle bursts with subtle drag and gentle downward drift.
        let drag = pow(0.18, dt)
        for index in sparkles.indices {
            sparkles[index].age += dt
            sparkles[index].vx *= CGFloat(drag)
            sparkles[index].vy = sparkles[index].vy * CGFloat(drag) + CGFloat(90 * dt) * motionFactor
            sparkles[index].x += sparkles[index].vx * CGFloat(dt)
            sparkles[index].y += sparkles[index].vy * CGFloat(dt)
            sparkles[index].rotation += sparkles[index].angularVelocity * dt
        }
        sparkles.removeAll { $0.age >= $0.lifetime }

        // Spawn gentle ambient floats when enabled.
        if ambientEnabled, bounds.width > 0, bounds.height > 0 {
            let interval: TimeInterval = reducedMotion ? 2.2 : 1.25
            ambientSpawnAccumulator += dt
            if ambientSpawnAccumulator >= interval {
                ambientSpawnAccumulator = 0
                spawnAmbientItem(in: bounds, mode: mode, theme: theme)
            }
        }
    }

    /// Spawns a joyful visual burst for a toddler keypress.
    @discardableResult
    public func spawnKeyPress(
        character: String?,
        in bounds: CGSize,
        mode: PlaygroundMode,
        theme: PlaygroundTheme,
        reducedMotion: Bool
    ) -> CGPoint {
        let origin = randomSpawnPoint(in: bounds, margin: 160)
        spawnForegroundBurst(
            character: character,
            at: origin,
            mode: mode,
            theme: theme,
            reducedMotion: reducedMotion
        )
        return origin
    }

    /// Spawns a visual burst directly where the pointer clicked on the playground.
    public func spawnPointerBurst(
        at point: CGPoint,
        in bounds: CGSize,
        mode: PlaygroundMode,
        theme: PlaygroundTheme,
        reducedMotion: Bool
    ) {
        let clamped = CGPoint(
            x: min(max(point.x, 40), max(40, bounds.width - 40)),
            y: min(max(point.y, 40), max(40, bounds.height - 40))
        )
        spawnForegroundBurst(
            character: nil,
            at: clamped,
            mode: mode,
            theme: theme,
            reducedMotion: reducedMotion
        )
    }

    /// Paints rainbow sparkle stardust as the toddler drags the mouse or trackpad.
    public func spawnPointerTrail(
        at point: CGPoint,
        theme: PlaygroundTheme,
        reducedMotion: Bool
    ) {
        if let last = lastTrailPoint {
            let dx = point.x - last.x
            let dy = point.y - last.y
            let distanceSq = dx * dx + dy * dy
            let minDist: CGFloat = reducedMotion ? 36 : 18
            if distanceSq < minDist * minDist, elapsedTime - lastTrailTimestamp < 0.04 {
                return
            }
        }
        lastTrailPoint = point
        lastTrailTimestamp = elapsedTime

        let count = reducedMotion ? 2 : 4
        let palette = theme.particlePalette
        for _ in 0..<count {
            let angle = Double.random(in: 0..<(Double.pi * 2))
            let speed = CGFloat.random(in: 24...95)
            appendSparkle(
                SparkleParticle(
                    id: UUID(),
                    x: point.x + CGFloat.random(in: -6...6),
                    y: point.y + CGFloat.random(in: -6...6),
                    vx: CGFloat(cos(angle)) * speed,
                    vy: CGFloat(sin(angle)) * speed - 25,
                    size: CGFloat.random(in: 7...16),
                    rotation: Double.random(in: 0..<(Double.pi * 2)),
                    angularVelocity: Double.random(in: -4...4),
                    color: palette.randomElement() ?? PaletteColor(hex: 0xFFFFFF),
                    isStar: Bool.random(),
                    age: 0,
                    lifetime: TimeInterval.random(in: 0.55...1.05)
                )
            )
        }
    }

    public func endPointerTrail() {
        lastTrailPoint = nil
    }

    // MARK: - Private helpers

    private func spawnForegroundBurst(
        character: String?,
        at point: CGPoint,
        mode: PlaygroundMode,
        theme: PlaygroundTheme,
        reducedMotion: Bool
    ) {
        let palette = theme.particlePalette
        let primaryColor = palette.randomElement() ?? PaletteColor(hex: 0xFFFFFF)
        let visual = makeVisual(for: character, mode: mode)
        let size = CGFloat.random(in: 145...240)

        appendItem(
            FloatingItem(
                id: UUID(),
                visual: visual,
                x: point.x,
                y: point.y,
                vx: CGFloat.random(in: -22...22),
                vy: -CGFloat.random(in: 65...105),
                baseSize: size,
                rotation: Double.random(in: -0.14...0.14),
                angularVelocity: Double.random(in: -0.35...0.35),
                wobblePhase: Double.random(in: 0..<(Double.pi * 2)),
                wobbleAmplitude: CGFloat.random(in: 10...26),
                color: primaryColor,
                age: 0,
                lifetime: reducedMotion ? 2.6 : 2.3,
                isBig: true
            )
        )

        appendRing(
            RippleRing(
                id: UUID(),
                x: point.x,
                y: point.y,
                startRadius: 28,
                endRadius: reducedMotion ? 175 : 235,
                lineWidth: 9,
                color: primaryColor,
                age: 0,
                lifetime: 0.9
            )
        )

        if !reducedMotion {
            appendRing(
                RippleRing(
                    id: UUID(),
                    x: point.x,
                    y: point.y,
                    startRadius: 16,
                    endRadius: 145,
                    lineWidth: 5,
                    color: palette.randomElement() ?? primaryColor,
                    age: 0,
                    lifetime: 0.65
                )
            )
        }

        let sparkleCount = reducedMotion ? 5 : 12
        for _ in 0..<sparkleCount {
            let angle = Double.random(in: 0..<(Double.pi * 2))
            let speed = CGFloat.random(in: 95...290)
            appendSparkle(
                SparkleParticle(
                    id: UUID(),
                    x: point.x,
                    y: point.y,
                    vx: CGFloat(cos(angle)) * speed,
                    vy: CGFloat(sin(angle)) * speed - 40,
                    size: CGFloat.random(in: 9...20),
                    rotation: Double.random(in: 0..<(Double.pi * 2)),
                    angularVelocity: Double.random(in: -6...6),
                    color: palette.randomElement() ?? primaryColor,
                    isStar: Bool.random(),
                    age: 0,
                    lifetime: TimeInterval.random(in: 0.65...1.25)
                )
            )
        }
    }

    private func spawnAmbientItem(in bounds: CGSize, mode: PlaygroundMode, theme: PlaygroundTheme) {
        guard items.count < Self.maxItems else { return }
        let margin = min(90, bounds.width * 0.15)
        let x = CGFloat.random(in: margin...max(margin, bounds.width - margin))
        let y = bounds.height + 40
        let palette = theme.particlePalette
        let color = palette.randomElement() ?? PaletteColor(hex: 0xFFFFFF)

        let visual: FloatingVisual
        switch mode {
        case .bubbles:
            visual = .shape(BubbleShapeKind.allCases.randomElement() ?? .bubble)
        case .magicMix, .abc123, .animals:
            visual = .emoji(mode.emojis.randomElement() ?? "⭐️")
        }

        appendItem(
            FloatingItem(
                id: UUID(),
                visual: visual,
                x: x,
                y: y,
                vx: CGFloat.random(in: -14...14),
                vy: -CGFloat.random(in: 55...95),
                baseSize: CGFloat.random(in: 48...88),
                rotation: Double.random(in: -0.25...0.25),
                angularVelocity: Double.random(in: -0.25...0.25),
                wobblePhase: Double.random(in: 0..<(Double.pi * 2)),
                wobbleAmplitude: CGFloat.random(in: 16...34),
                color: color,
                age: 0,
                lifetime: 5.5,
                isBig: false
            )
        )
    }

    private func makeVisual(for character: String?, mode: PlaygroundMode) -> FloatingVisual {
        let cleaned = KeyEventParser.extractDisplayCharacter(from: character)

        switch mode {
        case .magicMix:
            if let cleaned, Bool.random() {
                return .letter(character: cleaned, companionEmoji: nil)
            }
            return .emoji(mode.emojis.randomElement() ?? "🦄")

        case .abc123:
            if let cleaned {
                return .letter(
                    character: cleaned,
                    companionEmoji: KeyEventParser.alphabetCompanionEmoji(for: cleaned)
                )
            }
            // Non-alphanumeric key or pointer tap in ABC mode picks a cheerful random letter/number.
            let sample = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
            let picked = sample.randomElement().map(String.init) ?? "A"
            return .letter(
                character: picked,
                companionEmoji: KeyEventParser.alphabetCompanionEmoji(for: picked)
            )

        case .animals:
            return .emoji(mode.emojis.randomElement() ?? "🐶")

        case .bubbles:
            if Bool.random() {
                return .shape(BubbleShapeKind.allCases.randomElement() ?? .bubble)
            }
            return .emoji(mode.emojis.randomElement() ?? "🫧")
        }
    }

    private func randomSpawnPoint(in bounds: CGSize, margin: CGFloat) -> CGPoint {
        guard bounds.width > 0, bounds.height > 0 else { return .zero }
        let safeMarginX = min(margin, bounds.width * 0.25)
        let safeMarginY = min(margin, bounds.height * 0.25)
        return CGPoint(
            x: CGFloat.random(in: safeMarginX...max(safeMarginX, bounds.width - safeMarginX)),
            y: CGFloat.random(in: safeMarginY...max(safeMarginY, bounds.height - safeMarginY))
        )
    }

    private func appendItem(_ item: FloatingItem) {
        if items.count >= Self.maxItems {
            items.removeFirst(items.count - Self.maxItems + 1)
        }
        items.append(item)
    }

    private func appendRing(_ ring: RippleRing) {
        if rings.count >= Self.maxRings {
            rings.removeFirst(rings.count - Self.maxRings + 1)
        }
        rings.append(ring)
    }

    private func appendSparkle(_ sparkle: SparkleParticle) {
        if sparkles.count >= Self.maxSparkles {
            sparkles.removeFirst(sparkles.count - Self.maxSparkles + 1)
        }
        sparkles.append(sparkle)
    }

    private func seedBackdropElements() {
        orbs = [
            AmbientOrb(id: UUID(), baseX: 0.18, baseY: 0.26, radiusFactor: 0.24, driftSpeedX: 0.13, driftSpeedY: 0.09, phase: 0.0, colorIndex: 0),
            AmbientOrb(id: UUID(), baseX: 0.78, baseY: 0.22, radiusFactor: 0.28, driftSpeedX: -0.11, driftSpeedY: 0.12, phase: 1.4, colorIndex: 1),
            AmbientOrb(id: UUID(), baseX: 0.52, baseY: 0.74, radiusFactor: 0.30, driftSpeedX: 0.09, driftSpeedY: -0.10, phase: 2.7, colorIndex: 2),
            AmbientOrb(id: UUID(), baseX: 0.24, baseY: 0.78, radiusFactor: 0.20, driftSpeedX: -0.14, driftSpeedY: -0.08, phase: 4.1, colorIndex: 1),
            AmbientOrb(id: UUID(), baseX: 0.84, baseY: 0.68, radiusFactor: 0.22, driftSpeedX: 0.12, driftSpeedY: 0.11, phase: 5.2, colorIndex: 0)
        ]

        stars = (0..<55).map { idx in
            // Deterministic golden-ratio distribution so stars look natural and evenly balanced.
            let x = (Double(idx) * 0.61803398875).truncatingRemainder(dividingBy: 1.0)
            let y = (Double(idx) * 0.38196601125 + 0.13).truncatingRemainder(dividingBy: 1.0)
            return TwinklingStar(
                id: UUID(),
                normalizedX: x,
                normalizedY: y,
                radius: CGFloat(1.3 + Double(idx % 4) * 0.75),
                phase: Double(idx) * 0.73,
                speed: 1.1 + Double(idx % 5) * 0.35
            )
        }
    }
}
