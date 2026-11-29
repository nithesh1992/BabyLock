import AppKit
import ApplicationServices
import BabyLockCore
import Carbon.HIToolbox
import CoreGraphics
import Foundation
import os

/// Snapshot of macOS privacy permissions and global event tap readiness.
struct InterceptorStatus: Sendable, Equatable {
    let accessibilityGranted: Bool
    let inputMonitoringGranted: Bool
    let tapActive: Bool
    let secureInputActive: Bool
}

/// Thread-safe bridge between the C `CGEventTap` callback and the `@MainActor` coordinator.
private final class EventTapBridge: @unchecked Sendable {
    private struct State {
        var isLocked = false
        var tap: CFMachPort?
    }

    private let state = OSAllocatedUnfairLock(initialState: State())
    private let onToggleShortcut: @Sendable () -> Void
    private let onLockedKeyDown: @Sendable (String?) -> Void
    private let onTapStatusChanged: @Sendable (Bool) -> Void

    init(
        onToggleShortcut: @escaping @Sendable () -> Void,
        onLockedKeyDown: @escaping @Sendable (String?) -> Void,
        onTapStatusChanged: @escaping @Sendable (Bool) -> Void
    ) {
        self.onToggleShortcut = onToggleShortcut
        self.onLockedKeyDown = onLockedKeyDown
        self.onTapStatusChanged = onTapStatusChanged
    }

    func setLocked(_ locked: Bool) {
        state.withLock { $0.isLocked = locked }
    }

    func setTap(_ tap: CFMachPort?) {
        state.withLock { $0.tap = tap }
    }

    func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)

        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            let currentTap = state.withLock { $0.tap }
            if let currentTap {
                CGEvent.tapEnable(tap: currentTap, enable: true)
                let stillEnabled = CGEvent.tapIsEnabled(tap: currentTap)
                onTapStatusChanged(stillEnabled)
            }
            return pass
        }

        if type == .keyDown {
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            if KeyEventParser.isToggleShortcut(keyCode: keyCode, flags: event.flags) {
                // Swallow autorepeat as well so holding the shortcut cannot flip-flop lock state.
                if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                    onToggleShortcut()
                }
                return nil
            }
        }

        let locked = state.withLock { $0.isLocked }
        guard locked else { return pass }

        // Only swallow hardware media/volume/brightness keys (subtype 8);
        // pass auxiliary events such as extra mouse buttons (e.g. Wispr Flow triggers).
        if type.rawValue == KeyEventParser.nxSystemDefinedRawValue {
            let subtype = NSEvent(cgEvent: event)?.subtype.rawValue
            return subtype == KeyEventParser.auxControlButtonsSubtype ? nil : pass
        }

        if type == .keyDown, event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
            let character = extractUnicodeString(from: event)
            onLockedKeyDown(character)
        }

        return nil
    }

    private func extractUnicodeString(from event: CGEvent) -> String? {
        var actualLength = 0
        var buffer = [UniChar](repeating: 0, count: 8)
        event.keyboardGetUnicodeString(
            maxStringLength: buffer.count,
            actualStringLength: &actualLength,
            unicodeString: &buffer
        )
        guard actualLength > 0 else { return nil }
        return String(utf16CodeUnits: buffer, count: actualLength)
    }
}

/// Manages the macOS global `CGEventTap`, Accessibility/Input Monitoring checks, and Secure Input detection.
@MainActor
final class KeyboardInterceptor {
    private let logger = Logger(subsystem: "com.nithesh.babylock", category: "KeyboardInterceptor")

    private var bridge: EventTapBridge?
    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var retryTask: Task<Void, Never>?
    private var askedInputMonitoring = false

    var onToggleShortcut: (@MainActor () -> Void)?
    var onLockedKeyDown: (@MainActor (String?) -> Void)?
    var onStatusChanged: (@MainActor (InterceptorStatus) -> Void)?

    var isLocked: Bool = false {
        didSet {
            bridge?.setLocked(isLocked)
        }
    }

    func start(promptIfNeeded: Bool = true) {
        guard tap == nil else {
            notifyStatus()
            return
        }

        if promptIfNeeded, !AXIsProcessTrusted() {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
        }

        attemptInstallTap()
    }

    func stop() {
        retryTask?.cancel()
        retryTask = nil

        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        bridge?.setTap(nil)
        tap = nil
        runLoopSource = nil
        bridge = nil
        notifyStatus()
    }

    func currentStatus() -> InterceptorStatus {
        let tapActive: Bool
        if let tap {
            tapActive = CGEvent.tapIsEnabled(tap: tap)
        } else {
            tapActive = false
        }
        return InterceptorStatus(
            accessibilityGranted: AXIsProcessTrusted(),
            inputMonitoringGranted: CGPreflightListenEventAccess(),
            tapActive: tapActive,
            secureInputActive: IsSecureEventInputEnabled()
        )
    }

    func refreshAndRetryIfNeeded() {
        if tap == nil {
            attemptInstallTap()
        } else if let tap, !CGEvent.tapIsEnabled(tap: tap) {
            CGEvent.tapEnable(tap: tap, enable: true)
            notifyStatus()
        } else {
            notifyStatus()
        }
    }

    // MARK: - Tap installation

    private func attemptInstallTap() {
        guard tap == nil else { return }

        let eventBridge = EventTapBridge(
            onToggleShortcut: { [weak self] in
                Task { @MainActor [weak self] in
                    self?.onToggleShortcut?()
                }
            },
            onLockedKeyDown: { [weak self] character in
                Task { @MainActor [weak self] in
                    self?.onLockedKeyDown?(character)
                }
            },
            onTapStatusChanged: { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.notifyStatus()
                }
            }
        )
        eventBridge.setLocked(isLocked)

        let mask: CGEventMask =
            (CGEventMask(1) << CGEventType.keyDown.rawValue) |
            (CGEventMask(1) << CGEventType.keyUp.rawValue) |
            (CGEventMask(1) << CGEventType.flagsChanged.rawValue) |
            (CGEventMask(1) << KeyEventParser.nxSystemDefinedRawValue)

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let bridge = Unmanaged<EventTapBridge>.fromOpaque(refcon).takeUnretainedValue()
            return bridge.handle(type: type, event: event)
        }

        let createdTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(eventBridge).toOpaque()
        )

        guard let createdTap else {
            // Accessibility granted but tap still refused: macOS also requires Input Monitoring.
            if AXIsProcessTrusted(), !askedInputMonitoring {
                askedInputMonitoring = true
                logger.info("Accessibility granted but event tap refused; requesting Input Monitoring access.")
                _ = CGRequestListenEventAccess()
            }
            notifyStatus()
            scheduleRetry()
            return
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, createdTap, 0) else {
            CFMachPortInvalidate(createdTap)
            notifyStatus()
            scheduleRetry()
            return
        }

        eventBridge.setTap(createdTap)
        bridge = eventBridge
        tap = createdTap
        runLoopSource = source
        retryTask?.cancel()
        retryTask = nil

        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: createdTap, enable: true)
        logger.info("Global keyboard event tap installed and active.")
        notifyStatus()
    }

    private func scheduleRetry() {
        guard retryTask == nil else { return }
        retryTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.5))
                guard !Task.isCancelled, let self else { break }
                if self.tap != nil {
                    break
                }
                self.attemptInstallTap()
            }
            self?.retryTask = nil
        }
    }

    private func notifyStatus() {
        onStatusChanged?(currentStatus())
    }
}
