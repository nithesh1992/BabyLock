import BabyLockCore
import SwiftUI

/// GPU-accelerated SwiftUI toddler playground rendered with `TimelineView` + `Canvas`.
struct PlaygroundView: View {
    let settings: AppSettings
    let engine: PlaygroundEngine
    let onBoundsChange: (CGSize) -> Void
    let onPointerBurst: (CGPoint, CGSize) -> Void
    let onPointerTrail: (CGPoint) -> Void
    let onPointerEnd: () -> Void

    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @State private var isDragging = false
    @State private var showInitialHint = true
    @State private var hoveringHintZone = false

    private var effectiveReducedMotion: Bool {
        systemReduceMotion || settings.reducedIntensity
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size

            ZStack(alignment: .bottom) {
                TimelineView(.animation) { timeline in
                    Canvas { context, canvasSize in
                        engine.advance(
                            to: timeline.date,
                            in: canvasSize,
                            mode: settings.mode,
                            theme: settings.theme,
                            reducedMotion: effectiveReducedMotion,
                            ambientEnabled: settings.ambientAnimations
                        )

                        drawBackdrop(in: &context, size: canvasSize)
                        drawRings(in: &context)
                        drawSparkles(in: &context)
                        drawItems(in: &context)
                    }
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if !isDragging {
                                isDragging = true
                                onPointerBurst(value.location, size)
                            } else if settings.pointerSparkles {
                                onPointerTrail(value.location)
                            }
                        }
                        .onEnded { _ in
                            isDragging = false
                            onPointerEnd()
                        }
                )

                if settings.showUnlockHint {
                    unlockHintOverlay
                }
            }
            .onAppear {
                onBoundsChange(size)
                scheduleInitialHintFade()
            }
            .onChange(of: size) { _, newSize in
                onBoundsChange(newSize)
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Subtle Parent Unlock Pill

    private var unlockHintOverlay: some View {
        let visible = showInitialHint || hoveringHintZone
        return HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.system(size: 11, weight: .semibold))
            Text("⌃⌥⌘L to unlock")
                .font(.system(size: 13, weight: .medium, design: .rounded))
        }
        .foregroundStyle(.white.opacity(0.92))
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(.white.opacity(0.22), lineWidth: 1)
        )
        .opacity(visible ? 0.85 : 0.0)
        .animation(.easeInOut(duration: 0.45), value: visible)
        .padding(.bottom, 26)
        .frame(maxWidth: 260, minHeight: 72, alignment: .bottom)
        .contentShape(Rectangle())
        .onHover { hovering in
            hoveringHintZone = hovering
        }
    }

    private func scheduleInitialHintFade() {
        showInitialHint = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(4.5))
            showInitialHint = false
        }
    }

    // MARK: - Canvas Rendering

    private func drawBackdrop(in context: inout GraphicsContext, size: CGSize) {
        let theme = settings.theme
        let cycleDuration = effectiveReducedMotion ? 42.0 : 22.0
        let (startColor, endColor) = theme.gradient(at: engine.elapsedTime, cycleDuration: cycleDuration)

        let rect = CGRect(origin: .zero, size: size)
        let angleShift = sin(engine.elapsedTime * 0.14) * 0.18
        context.fill(
            Path(rect),
            with: .linearGradient(
                Gradient(colors: [startColor.swiftUIColor(), endColor.swiftUIColor()]),
                startPoint: CGPoint(x: size.width * CGFloat(0.1 + angleShift), y: 0),
                endPoint: CGPoint(x: size.width * CGFloat(0.9 - angleShift), y: size.height)
            )
        )

        // Drifting ambient aurora orbs.
        let orbColors = theme.orbColors
        let minDim = min(size.width, size.height)
        let orbSpeedScale = effectiveReducedMotion ? 0.35 : 1.0
        for orb in engine.orbs {
            let t = engine.elapsedTime * orbSpeedScale
            let cx = size.width * CGFloat(orb.baseX + sin(t * orb.driftSpeedX + orb.phase) * 0.09)
            let cy = size.height * CGFloat(orb.baseY + cos(t * orb.driftSpeedY + orb.phase) * 0.09)
            let radius = minDim * CGFloat(orb.radiusFactor)
            let color = orbColors[orb.colorIndex % max(1, orbColors.count)]
            let orbOpacity = theme == .starryNight ? 0.16 : 0.22

            let orbRect = CGRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2)
            context.fill(
                Path(ellipseIn: orbRect),
                with: .radialGradient(
                    Gradient(colors: [color.swiftUIColor(opacity: orbOpacity), color.swiftUIColor(opacity: 0)]),
                    center: CGPoint(x: cx, y: cy),
                    startRadius: 0,
                    endRadius: radius
                )
            )
        }

        // Twinkling stars for Starry Night theme.
        if theme.hasTwinklingStars {
            for star in engine.stars {
                let twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(engine.elapsedTime * star.speed + star.phase))
                let sx = size.width * CGFloat(star.normalizedX)
                let sy = size.height * CGFloat(star.normalizedY)
                let r = star.radius
                let starRect = CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)
                context.fill(
                    Path(ellipseIn: starRect),
                    with: .color(Color.white.opacity(twinkle * 0.85))
                )
            }
        }
    }

    private func drawRings(in context: inout GraphicsContext) {
        for ring in engine.rings {
            let r = ring.currentRadius
            let rect = CGRect(x: ring.x - r, y: ring.y - r, width: r * 2, height: r * 2)
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(ring.color.swiftUIColor(opacity: ring.opacity)),
                style: StrokeStyle(lineWidth: ring.lineWidth * CGFloat(1.0 - ring.progress * 0.45), lineCap: .round)
            )
        }
    }

    private func drawSparkles(in context: inout GraphicsContext) {
        for sparkle in engine.sparkles {
            context.drawLayer { layer in
                layer.opacity = sparkle.opacity
                layer.translateBy(x: sparkle.x, y: sparkle.y)
                layer.rotate(by: .radians(sparkle.rotation))
                layer.scaleBy(x: sparkle.scale, y: sparkle.scale)

                let path: Path
                if sparkle.isStar {
                    path = Self.fourPointStarPath(radius: sparkle.size * 0.65)
                } else {
                    let half = sparkle.size * 0.45
                    path = Path(ellipseIn: CGRect(x: -half, y: -half, width: half * 2, height: half * 2))
                }
                layer.fill(path, with: .color(sparkle.color.swiftUIColor()))
            }
        }
    }

    private func drawItems(in context: inout GraphicsContext) {
        for item in engine.items {
            context.drawLayer { layer in
                layer.opacity = item.opacity
                layer.translateBy(x: item.x, y: item.y)
                layer.rotate(by: .radians(item.rotation))
                layer.scaleBy(x: item.scale, y: item.scale)

                if item.isBig {
                    layer.addFilter(.shadow(color: Color.black.opacity(0.24), radius: 14, x: 0, y: 8))
                }

                switch item.visual {
                case .emoji(let symbol):
                    let text = Text(symbol)
                        .font(.system(size: item.baseSize * 0.78))
                    let resolved = layer.resolve(text)
                    layer.draw(resolved, at: .zero, anchor: .center)

                case .letter(let character, let companionEmoji):
                    let letterText = Text(character)
                        .font(.system(size: item.baseSize * 0.86, weight: .heavy, design: .rounded))
                        .foregroundStyle(item.color.swiftUIColor())
                    let resolvedLetter = layer.resolve(letterText)
                    layer.draw(resolvedLetter, at: .zero, anchor: .center)

                    if let companionEmoji {
                        let badgeOffset = CGPoint(x: item.baseSize * 0.46, y: -item.baseSize * 0.34)
                        let badgeText = Text(companionEmoji)
                            .font(.system(size: item.baseSize * 0.38))
                        let resolvedBadge = layer.resolve(badgeText)
                        layer.draw(resolvedBadge, at: badgeOffset, anchor: .center)
                    }

                case .shape(let kind):
                    drawBubbleShape(kind, size: item.baseSize * 0.52, color: item.color, in: &layer)
                }
            }
        }
    }

    private func drawBubbleShape(
        _ kind: BubbleShapeKind,
        size radius: CGFloat,
        color: PaletteColor,
        in context: inout GraphicsContext
    ) {
        switch kind {
        case .bubble:
            let rect = CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)
            let circle = Path(ellipseIn: rect)
            context.fill(
                circle,
                with: .radialGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.35),
                        color.swiftUIColor(opacity: 0.30),
                        color.swiftUIColor(opacity: 0.65)
                    ]),
                    center: CGPoint(x: -radius * 0.25, y: -radius * 0.25),
                    startRadius: radius * 0.08,
                    endRadius: radius * 1.05
                )
            )
            context.stroke(circle, with: .color(Color.white.opacity(0.7)), lineWidth: max(2, radius * 0.06))
            // Specular highlight dot
            let highlightSize = radius * 0.32
            let highlightRect = CGRect(
                x: -radius * 0.52,
                y: -radius * 0.52,
                width: highlightSize,
                height: highlightSize * 0.65
            )
            context.fill(Path(ellipseIn: highlightRect), with: .color(Color.white.opacity(0.65)))

        case .star:
            let path = Self.fivePointStarPath(outerRadius: radius, innerRadius: radius * 0.48)
            context.fill(path, with: .color(color.swiftUIColor(opacity: 0.92)))
            context.stroke(path, with: .color(Color.white.opacity(0.65)), lineWidth: 3)

        case .heart:
            let path = Self.heartPath(radius: radius)
            context.fill(path, with: .color(color.swiftUIColor(opacity: 0.92)))
            context.stroke(path, with: .color(Color.white.opacity(0.65)), lineWidth: 3)

        case .diamond:
            let path = Self.diamondPath(radius: radius)
            context.fill(path, with: .color(color.swiftUIColor(opacity: 0.88)))
            context.stroke(path, with: .color(Color.white.opacity(0.7)), lineWidth: 3)
        }
    }

    // MARK: - Procedural Vector Paths

    private static func fourPointStarPath(radius: CGFloat) -> Path {
        let inner = radius * 0.32
        var path = Path()
        for i in 0..<8 {
            let r = i.isMultiple(of: 2) ? radius : inner
            let angle = Double(i) * (Double.pi / 4.0)
            let point = CGPoint(x: CGFloat(cos(angle)) * r, y: CGFloat(sin(angle)) * r)
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    private static func fivePointStarPath(outerRadius: CGFloat, innerRadius: CGFloat) -> Path {
        var path = Path()
        let startAngle = -Double.pi / 2.0
        for i in 0..<10 {
            let r = i.isMultiple(of: 2) ? outerRadius : innerRadius
            let angle = startAngle + Double(i) * (Double.pi / 5.0)
            let point = CGPoint(x: CGFloat(cos(angle)) * r, y: CGFloat(sin(angle)) * r)
            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    private static func heartPath(radius: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: radius * 0.85))
        path.addCurve(
            to: CGPoint(x: -radius, y: -radius * 0.15),
            control1: CGPoint(x: -radius * 0.65, y: radius * 0.45),
            control2: CGPoint(x: -radius, y: radius * 0.20)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: -radius * 0.35),
            control1: CGPoint(x: -radius, y: -radius * 0.85),
            control2: CGPoint(x: -radius * 0.15, y: -radius * 0.90)
        )
        path.addCurve(
            to: CGPoint(x: radius, y: -radius * 0.15),
            control1: CGPoint(x: radius * 0.15, y: -radius * 0.90),
            control2: CGPoint(x: radius, y: -radius * 0.85)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: radius * 0.85),
            control1: CGPoint(x: radius, y: radius * 0.20),
            control2: CGPoint(x: radius * 0.65, y: radius * 0.45)
        )
        path.closeSubpath()
        return path
    }

    private static func diamondPath(radius: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: -radius))
        path.addLine(to: CGPoint(x: radius * 0.82, y: 0))
        path.addLine(to: CGPoint(x: 0, y: radius))
        path.addLine(to: CGPoint(x: -radius * 0.82, y: 0))
        path.closeSubpath()
        return path
    }
}
