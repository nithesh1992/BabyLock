import AppKit
import QuartzCore

// MARK: - Playground: full-screen animation on the chosen display

final class Playground: NSPanel {
    let view: PlayView

    init(screen: NSScreen, sound: Bool) {
        view = PlayView(frame: NSRect(origin: .zero, size: screen.frame.size), sound: sound)
        // Non-activating, so clicks here never steal focus from the app you're working in.
        super.init(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        hidesOnDeactivate = false
        backgroundColor = .black
        contentView = view
        setFrame(screen.frame, display: true)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class PlayView: NSView {
    private let emojis = Array("🐶🐱🐰🦊🐻🐼🐨🐯🦁🐮🐷🐸🐵🐥🦄🐝🦋🐢🐙🐳🐬🌈⭐️🌟🍎🍓🍌🎈🎉🌸🌼🚗🚀⚽️🎵❤️").map(String.init)
    private let sounds = ["Pop", "Tink", "Bottle", "Purr", "Morse", "Frog"]
    private let sound: Bool
    private var lastSound = Date.distantPast
    private var idle: Timer?

    init(frame: NSRect, sound: Bool) {
        self.sound = sound
        super.init(frame: frame)
        wantsLayer = true
        layer = makeBackground()
        idle = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in self?.spawn(big: false) }
    }
    required init?(coder: NSCoder) { fatalError() }

    deinit { idle?.invalidate() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { play(nil, at: convert(event.locationInWindow, from: nil)) }

    /// One key press: a big emoji (or the letter itself) plus a colour ring and a soft sound.
    func play(_ chars: String?, at point: CGPoint? = nil) {
        let letter = chars?.uppercased().first.flatMap { $0.isLetter || $0.isNumber ? String($0) : nil }
        let p = spawn(letter.flatMap { Bool.random() ? $0 : nil }, at: point)
        ring(at: p)
        if sound, Date().timeIntervalSince(lastSound) > 0.15, let s = NSSound(named: sounds.randomElement()!)?.copy() as? NSSound {
            lastSound = Date()
            s.volume = 0.35
            s.play()
        }
    }

    private func makeBackground() -> CALayer {
        let g = CAGradientLayer()
        let palette: [[NSColor]] = [[.systemIndigo, .systemPurple], [.systemTeal, .systemBlue], [.systemPink, .systemOrange]]
        g.colors = palette[0].map(\.cgColor)
        g.startPoint = CGPoint(x: 0, y: 0)
        g.endPoint = CGPoint(x: 1, y: 1)
        let shift = CAKeyframeAnimation(keyPath: "colors")
        shift.values = (palette + [palette[0]]).map { $0.map(\.cgColor) }
        shift.duration = 18
        shift.repeatCount = .infinity
        g.add(shift, forKey: "shift")
        return g
    }

    @discardableResult
    private func spawn(_ text: String? = nil, at point: CGPoint? = nil, big: Bool = true) -> CGPoint {
        guard let root = layer, root.sublayers?.count ?? 0 < 150 else { return point ?? .zero }
        let size: CGFloat = big ? .random(in: 150...260) : .random(in: 50...90)
        let p = point ?? CGPoint(x: .random(in: size...max(size, bounds.width - size)),
                                 y: .random(in: size...max(size, bounds.height - size)))
        let t = CATextLayer()
        t.string = text ?? emojis.randomElement()!
        t.fontSize = size * 0.8
        t.alignmentMode = .center
        t.foregroundColor = NSColor(hue: .random(in: 0...1), saturation: 0.7, brightness: 1, alpha: 1).cgColor
        t.contentsScale = window?.backingScaleFactor ?? 2
        t.bounds = CGRect(x: 0, y: 0, width: size * 1.4, height: size)
        t.position = p
        t.opacity = 0
        animate(t, in: root, duration: big ? 2.2 : 4, rise: big ? 160 : 300, pop: big)
        return p
    }

    private func ring(at p: CGPoint) {
        guard let root = layer else { return }
        let r = CAShapeLayer()
        r.path = CGPath(ellipseIn: CGRect(x: -60, y: -60, width: 120, height: 120), transform: nil)
        r.position = p
        r.fillColor = nil
        r.strokeColor = NSColor(hue: .random(in: 0...1), saturation: 0.6, brightness: 1, alpha: 1).cgColor
        r.lineWidth = 10
        r.opacity = 0
        let grow = CABasicAnimation(keyPath: "transform.scale")
        grow.fromValue = 0.3
        grow.toValue = 3.5
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.9
        fade.toValue = 0
        finish(r, in: root, group: [grow, fade], duration: 0.9)
    }

    private func animate(_ l: CALayer, in root: CALayer, duration: CFTimeInterval, rise: CGFloat, pop: Bool) {
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = pop ? [0.2, 1.25, 1] : [0.8, 1]
        scale.keyTimes = pop ? [0, 0.15, 0.25] : [0, 1]
        let move = CABasicAnimation(keyPath: "position.y")
        move.byValue = rise
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.toValue = CGFloat.random(in: -0.6...0.6)
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]
        fade.keyTimes = [0, 0.1, 0.6, 1]
        finish(l, in: root, group: [scale, move, spin, fade], duration: duration)
    }

    private func finish(_ l: CALayer, in root: CALayer, group anims: [CAAnimation], duration: CFTimeInterval) {
        let g = CAAnimationGroup()
        g.animations = anims
        g.duration = duration
        g.timingFunction = CAMediaTimingFunction(name: .easeOut)
        CATransaction.begin()
        CATransaction.setCompletionBlock { l.removeFromSuperlayer() }
        root.addSublayer(l)
        l.add(g, forKey: nil)
        CATransaction.commit()
    }
}

// MARK: - Menu-bar app + keyboard lock

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let defaults = UserDefaults.standard
    private var tap: CFMachPort?
    private var panel: Playground?
    private var locked: Bool { panel != nil }

    // Key code for the ⌃⌥⌘L toggle (lock and unlock).
    private let keyL: Int64 = 37

    func applicationDidFinishLaunching(_ note: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        updateIcon()
        // Prompt once; then poll quietly until the user flips the switch.
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
        installTap()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            if self?.panel?.screen == nil { self?.unlock() }
        }
    }

    private var askedInputMonitoring = false

    private func installTap() {
        // keyDown, keyUp, flagsChanged, plus NX_SYSDEFINED (14) for media/brightness keys.
        let mask: CGEventMask = [10, 11, 12, 14].reduce(0) { $0 | 1 << $1 }
        tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                eventsOfInterest: mask, callback: { _, type, event, refcon in
            Unmanaged<AppDelegate>.fromOpaque(refcon!).takeUnretainedValue().handle(type, event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque())
        guard let tap else {
            // Trusted but still refused: macOS also wants Input Monitoring. Ask once, then keep retrying.
            if AXIsProcessTrusted(), !askedInputMonitoring {
                askedInputMonitoring = true
                NSLog("BabyLock: accessibility granted but event tap refused; requesting Input Monitoring")
                CGRequestListenEventAccess()
            }
            Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self] _ in self?.installTap() }
            return
        }
        NSLog("BabyLock: keyboard lock ready")
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        }
        if type == .keyDown, event.flags.isSuperset(of: [.maskControl, .maskAlternate, .maskCommand]),
           event.getIntegerValueField(.keyboardEventKeycode) == keyL {
            // Autorepeat is swallowed too, so holding the keys can't flip-flop the lock.
            if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                DispatchQueue.main.async { self.locked ? self.unlock() : self.lock(on: self.lastScreen) }
            }
            return nil
        }
        guard locked else { return pass }
        // Only media keys (subtype 8) are swallowed; extra mouse buttons (Wispr's trigger) pass.
        if type.rawValue == 14 { return NSEvent(cgEvent: event)?.subtype.rawValue == 8 ? nil : pass }
        if type == .keyDown, event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
            let chars = NSEvent(cgEvent: event)?.charactersIgnoringModifiers
            DispatchQueue.main.async { self.panel?.view.play(chars) }
        }
        return nil
    }

    // MARK: Lock / unlock

    private var lastScreen: NSScreen {
        let name = defaults.string(forKey: "screen")
        return NSScreen.screens.first { $0.localizedName == name } ?? NSScreen.screens.last ?? NSScreen.main!
    }

    private func lock(on screen: NSScreen) {
        guard tap != nil else { return openAccessibility() }
        defaults.set(screen.localizedName, forKey: "screen")
        panel?.orderOut(nil)
        panel = Playground(screen: screen, sound: defaults.object(forKey: "sound") as? Bool ?? true)
        panel?.orderFrontRegardless()
        updateIcon()
    }

    private func unlock() {
        panel?.orderOut(nil)
        panel = nil
        updateIcon()
    }

    private func updateIcon() {
        item.button?.image = Art.menuBaby(locked: locked)
        item.button?.setAccessibilityLabel(locked ? "Keyboard locked" : "BabyLock")
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if tap == nil {
            menu.addItem(action("Grant Accessibility access…") { [weak self] in self?.openAccessibility() })
        } else if locked {
            menu.addItem(action("Unlock keyboard  (⌃⌥⌘L)") { [weak self] in self?.unlock() })
        } else {
            let header = NSMenuItem(title: "Lock keyboard, animate on:", action: nil, keyEquivalent: "")
            header.isEnabled = false
            menu.addItem(header)
            let last = lastScreen
            for screen in NSScreen.screens {
                let i = action(screen.localizedName) { [weak self] in self?.lock(on: screen) }
                i.indentationLevel = 1
                i.state = screen == last ? .on : .off
                menu.addItem(i)
            }
            let hint = NSMenuItem(title: "⌃⌥⌘L toggles lock on the ✓ display", action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
        }
        menu.addItem(.separator())
        let soundOn = defaults.object(forKey: "sound") as? Bool ?? true
        let s = action("Sounds") { [weak self] in self?.defaults.set(!soundOn, forKey: "sound") }
        s.state = soundOn ? .on : .off
        menu.addItem(s)
        menu.addItem(action("Quit BabyLock") { NSApp.terminate(nil) })
    }

    private func openAccessibility() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    private func action(_ title: String, _ run: @escaping () -> Void) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: #selector(Handler.fire), keyEquivalent: "")
        let h = Handler(run)
        i.target = h
        i.representedObject = h // keeps the handler alive as long as the item
        return i
    }
}

final class Handler: NSObject {
    let run: () -> Void
    init(_ run: @escaping () -> Void) { self.run = run }
    @objc func fire() { run() }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
