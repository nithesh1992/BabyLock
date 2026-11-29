import AppKit

/// All BabyLock artwork, drawn procedurally in CoreGraphics so there are no image assets to manage.
public enum Art {
    private static func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    private static func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    private static func p(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
        NSPoint(x: x, y: y)
    }

    /// A bow centred at (x, y): two rounded loops and a knot.
    private static func bow(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSBezierPath {
        let path = NSBezierPath()
        for sign: CGFloat in [-1, 1] {
            path.move(to: p(x, y))
            path.curve(
                to: p(x + sign * w, y + h * 0.45),
                controlPoint1: p(x + sign * w * 0.3, y + h * 0.55),
                controlPoint2: p(x + sign * w * 0.8, y + h * 0.75)
            )
            path.curve(
                to: p(x + sign * w, y - h * 0.45),
                controlPoint1: p(x + sign * w * 1.15, y + h * 0.2),
                controlPoint2: p(x + sign * w * 1.15, y - h * 0.2)
            )
            path.curve(
                to: p(x, y),
                controlPoint1: p(x + sign * w * 0.8, y - h * 0.75),
                controlPoint2: p(x + sign * w * 0.3, y - h * 0.55)
            )
            path.close()
        }
        return path
    }

    /// 18pt template image for the menu bar: a little girl's face with a bow, plus a padlock while locked.
    public static func menuBaby(locked: Bool) -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSGraphicsContext.saveGraphicsState()
            defer { NSGraphicsContext.restoreGraphicsState() }

            NSColor.black.set()
            let head = circle(9, 7.4, 6.4)
            head.lineWidth = 1.5
            head.stroke()

            // Side-swept fringe.
            let fringe = NSBezierPath()
            fringe.move(to: p(3.4, 10))
            fringe.curve(to: p(11.2, 12.4), controlPoint1: p(6, 12.6), controlPoint2: p(8.8, 10.4))
            fringe.lineWidth = 1.2
            fringe.lineCapStyle = .round
            fringe.stroke()

            // Bow on top, on a cleared patch so it reads cleanly.
            NSGraphicsContext.current?.compositingOperation = .clear
            bow(12.4, 14.4, 3.4, 4.4).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            bow(12.4, 14.4, 2.8, 3.4).fill()

            circle(6.6, 7.8, 1).fill()
            circle(11.4, 7.8, 1).fill()

            let smile = NSBezierPath()
            smile.move(to: p(6.9, 5.4))
            smile.appendArc(withCenter: p(9, 5.4), radius: 2.1, startAngle: 180, endAngle: 0, clockwise: false)
            smile.close()
            smile.fill()

            guard locked else { return true }

            // Punch a round hole in the face (clear of the eye), then draw a small padlock in it.
            NSGraphicsContext.current?.compositingOperation = .clear
            circle(14.8, 3.6, 4.4).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            NSBezierPath(roundedRect: NSRect(x: 12.2, y: 0.8, width: 5.2, height: 3.8), xRadius: 1, yRadius: 1).fill()
            let shackle = NSBezierPath()
            shackle.move(to: p(13.4, 4.4))
            shackle.appendArc(withCenter: p(14.8, 5.2), radius: 1.4, startAngle: 180, endAngle: 0, clockwise: true)
            shackle.line(to: p(16.2, 4.4))
            shackle.lineWidth = 1.2
            shackle.stroke()
            return true
        }
        img.isTemplate = true
        return img
    }

    /// Renders the procedural BabyLock app icon into an `NSImage` for in-app SwiftUI surfaces.
    public static func appIconImage(size: CGFloat = 128) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            drawAppIcon(size: size)
            return true
        }
        image.isTemplate = false
        return image
    }

    /// The app icon, drawn into the current context at `size` points (designed on a 1024 grid).
    public static func drawAppIcon(size: CGFloat) {
        guard let context = NSGraphicsContext.current else { return }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        let scale = NSAffineTransform()
        scale.scale(by: size / 1024)
        scale.concat()

        // Squircle tile with the playground's indigo → pink gradient.
        let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
        if let gradient = NSGradient(colors: [rgb(0xFF7AB6), rgb(0x9B5CF6), rgb(0x5B5BF0)]) {
            gradient.draw(in: tile, angle: 70)
        } else {
            rgb(0x9B5CF6).setFill()
            tile.fill()
        }

        // Confetti: the animation she sees.
        NSGraphicsContext.saveGraphicsState()
        tile.addClip()
        let confetti: [(CGFloat, CGFloat, CGFloat, UInt32)] = [
            (200, 820, 22, 0xFFE066), (820, 830, 16, 0x7CF0C8), (860, 620, 12, 0xFFFFFF),
            (170, 600, 14, 0x7CF0C8), (300, 880, 10, 0xFFFFFF), (180, 340, 12, 0xFFE066),
            (250, 200, 16, 0xFFFFFF), (870, 450, 10, 0xFFE066)
        ]
        for (x, y, r, colorHex) in confetti {
            rgb(colorHex, 0.9).setFill()
            circle(x, y, r).fill()
        }
        NSGraphicsContext.restoreGraphicsState()

        let skin = rgb(0xFFD7B5)
        let hair = rgb(0x1F1A1E)
        let sheen = rgb(0x463B44)
        let pink = rgb(0xFF5C93)

        let shadow = NSShadow()
        shadow.shadowColor = rgb(0x2A1060, 0.35)
        shadow.shadowOffset = NSSize(width: 0, height: -14)
        shadow.shadowBlurRadius = 30

        // A curl: filled circle with a little spiral of sheen.
        func curl(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, flip: Bool = false) {
            hair.setFill()
            circle(x, y, r).fill()
            let arc = NSBezierPath()
            arc.appendArc(
                withCenter: p(x, y),
                radius: r * 0.55,
                startAngle: flip ? 340 : 200,
                endAngle: flip ? 100 : 80,
                clockwise: !flip
            )
            arc.lineWidth = r * 0.12
            arc.lineCapStyle = .round
            sheen.setStroke()
            arc.stroke()
        }

        // Side curls cascading to the shoulders, left side; mirrored for the right.
        let sideCurls: [(CGFloat, CGFloat, CGFloat)] = [
            (262, 540, 62), (236, 455, 62), (232, 370, 60),
            (250, 290, 56), (300, 232, 50)
        ]

        // Long hair behind the face, shadowed as one shape.
        let cg = context.cgContext
        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        cg.beginTransparencyLayer(auxiliaryInfo: nil)
        hair.setFill()
        circle(512, 492, 262).fill()
        NSBezierPath(roundedRect: NSRect(x: 240, y: 260, width: 544, height: 260), xRadius: 60, yRadius: 60).fill()
        for (x, y, r) in sideCurls {
            curl(x, y, r)
            curl(1024 - x, y, r, flip: true)
        }
        cg.endTransparencyLayer()
        NSGraphicsContext.restoreGraphicsState()

        // Face.
        NSGraphicsContext.saveGraphicsState()
        shadow.shadowBlurRadius = 18
        shadow.shadowOffset = NSSize(width: 0, height: -6)
        shadow.set()
        skin.setFill()
        circle(512, 466, 225).fill()
        NSGraphicsContext.restoreGraphicsState()

        // Curly fringe over the forehead, clipped to the head.
        NSGraphicsContext.saveGraphicsState()
        circle(512, 470, 232).addClip()
        let fringe: [(CGFloat, CGFloat, CGFloat)] = [
            (295, 560, 50), (372, 608, 48), (455, 632, 46),
            (540, 636, 46), (622, 620, 48), (695, 584, 50), (748, 528, 48)
        ]
        hair.setFill()
        let crown = NSBezierPath()
        crown.move(to: p(260, 500))
        fringe.forEach { crown.line(to: p($0.0, $0.1)) }
        crown.line(to: p(780, 470))
        crown.line(to: p(780, 760))
        crown.line(to: p(260, 760))
        crown.close()
        crown.fill()
        for (i, (x, y, r)) in fringe.enumerated() {
            curl(x, y, r, flip: i >= fringe.count / 2)
        }
        NSGraphicsContext.restoreGraphicsState()

        // Pink bow clipped in at the side.
        NSGraphicsContext.saveGraphicsState()
        let tilt = NSAffineTransform()
        tilt.translateX(by: 690, yBy: 668)
        tilt.rotate(byDegrees: -28)
        tilt.concat()
        shadow.shadowBlurRadius = 12
        shadow.set()
        pink.setFill()
        bow(0, 0, 82, 78).fill()
        NSShadow().set()
        rgb(0xE0457B).setFill()
        circle(0, 0, 21).fill()
        NSGraphicsContext.restoreGraphicsState()

        // Eyes, nose, cheeks.
        rgb(0x3A2A40).setFill()
        for x: CGFloat in [428, 596] {
            NSBezierPath(ovalIn: NSRect(x: x - 32, y: 446, width: 64, height: 70)).fill()
        }
        NSColor.white.setFill()
        circle(440, 494, 11).fill()
        circle(608, 494, 11).fill()
        rgb(0xE9A27E).setFill()
        NSBezierPath(ovalIn: NSRect(x: 497, y: 406, width: 30, height: 20)).fill()
        rgb(0xFF8FA3, 0.55).setFill()
        circle(364, 400, 44).fill()
        circle(660, 400, 44).fill()

        // Big open smile with two tiny front teeth.
        let mouth = NSBezierPath()
        mouth.move(to: p(450, 378))
        mouth.curve(to: p(574, 378), controlPoint1: p(490, 390), controlPoint2: p(534, 390))
        mouth.curve(to: p(450, 378), controlPoint1: p(570, 290), controlPoint2: p(454, 290))
        mouth.close()
        rgb(0x8A2F3A).setFill()
        mouth.fill()
        NSGraphicsContext.saveGraphicsState()
        mouth.addClip()
        rgb(0xFF7A8A).setFill()
        NSBezierPath(ovalIn: NSRect(x: 470, y: 300, width: 84, height: 54)).fill()
        NSColor.white.setFill()
        NSBezierPath(roundedRect: NSRect(x: 492, y: 360, width: 19, height: 30), xRadius: 6, yRadius: 6).fill()
        NSBezierPath(roundedRect: NSRect(x: 513, y: 360, width: 19, height: 30), xRadius: 6, yRadius: 6).fill()
        NSGraphicsContext.restoreGraphicsState()

        // Lock badge.
        NSGraphicsContext.saveGraphicsState()
        shadow.shadowBlurRadius = 30
        shadow.shadowOffset = NSSize(width: 0, height: -14)
        shadow.set()
        NSColor.white.setFill()
        circle(756, 252, 108).fill()
        NSGraphicsContext.restoreGraphicsState()

        let lockColor = rgb(0x5B5BF0)
        lockColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: 701, y: 186, width: 110, height: 88), xRadius: 18, yRadius: 18).fill()
        let shackle = NSBezierPath()
        shackle.move(to: p(722, 271))
        shackle.appendArc(withCenter: p(756, 298), radius: 34, startAngle: 180, endAngle: 0, clockwise: true)
        shackle.line(to: p(790, 271))
        shackle.lineWidth = 18
        lockColor.setStroke()
        shackle.stroke()
        NSColor.white.setFill()
        circle(756, 238, 13).fill()
        NSBezierPath(roundedRect: NSRect(x: 750, y: 204, width: 12, height: 32), xRadius: 6, yRadius: 6).fill()
    }
}
