<p align="center">
  <img src="assets/icon.png" alt="BabyLock Icon" width="160" height="160" />
</p>

# BabyLock

[![Platform: macOS](https://img.shields.io/badge/Platform-macOS-000000?style=flat-square&logo=apple)](https://www.apple.com/macos/)
[![Swift: 5.9+](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift)](https://swift.org/)
[![macOS: 14.0+ (Sonoma)](https://img.shields.io/badge/macOS-14.0%2B%20Sonoma-007AFF?style=flat-square)](https://www.apple.com/macos/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square)](LICENSE)

**Turn frantic keyboard smashes into colorful animations and gentle musical chimes — while keeping your work and open apps completely safe.**

BabyLock is a lightweight, native macOS SwiftUI menu-bar app built for work-from-home parents. When your toddler rushes over to "help" you type, BabyLock intercepts all keyboard input and transforms key mashing into a vibrant visual playground of floating letters, cheerful emojis, bubbles, and soft pentatonic chimes on the display of your choice.

---

## Why BabyLock?

Like many parents working remotely, my desk is an irresistible playground for my toddler daughter. She loves running over to sit on my lap and enthusiastically smash whatever keyboard is in front of her.

A standard keyboard-lock or screen-cleaner app just turns the display black or locks input silently, which immediately leads to confusion and tears. I looked into the classic **Baby Smash** app, but wanted something modern, native to macOS, and tailored to my exact multi-monitor desk setup.

---

## What BabyLock does

- **Swallows every keystroke.** Uses a low-level macOS event tap (`CGEventTap`) to capture and suppress `keyDown`, `keyUp`, and modifier keys before they ever reach your terminal, IDE, or Slack.
- **Blocks hardware media keys.** Swallows volume, mute, and display brightness keys (`NX_SYSDEFINED` subtype 8), while allowing auxiliary mouse triggers (such as Wispr Flow) to pass through safely.
- **Modern SwiftUI Control Center popover.** Click the menu bar icon for tactile Lock/Unlock controls, visual multi-monitor cards, theme swatches, playground modes, live sound controls, and guided permission / Secure Keyboard Entry diagnostics.
- **Multi-monitor aware & live switching.** Identifies monitors by hardware `CGDirectDisplayID` (disambiguating identical display models cleanly), re-aligns automatically on display resize/rearrangement, and lets you switch displays live without unlocking.
- **Non-activating window.** The playground is hosted inside a thin `NSPanel.nonactivatingPanel` at `.screenSaver` level. Toddler clicks and drags on the playground never steal window focus from your active apps.
- **GPU-accelerated SwiftUI `Canvas` playground.** Renders 4 curated themes (*Aurora Dream*, *Sunny Meadow*, *Starry Night*, *Candy Pop*) and 4 playful modes (*Magic Mix*, *ABC & 123* with A–Z phonics companion emojis, *Animal Friends*, and *Shapes & Bubbles*), plus rainbow sparkle drag trails and gentle motion support.
- **Ear-friendly audio.** Plays zero-asset synthesized C-major pentatonic chimes via `AVAudioEngine` (every random key smash sounds musical!), classic cached macOS system pops, or silent mode — with live volume control capped at 70%, 130ms throttling, and optional *"Say ABCs"* voice feedback via `AVSpeechSynthesizer`.
- **Instant parent toggle (`⌃⌥⌘L`).** Press `Control + Option + Command + L` to lock or unlock in a split second. Autorepeat is ignored, and an optional subtle corner hint fades out automatically after locking.
- **Zero asset bloat & 100% code-drawn.** No bundled image or audio assets and zero third-party dependencies — the 1024px app icon, dynamic menu bar icon, playground shapes, and pentatonic chimes are all generated cleanly in Swift.

---

## Quick Reference

| Action | Shortcut / Control | Description |
| :--- | :--- | :--- |
| **Toggle Lock** | `⌃⌥⌘L` (`Ctrl + Opt + Cmd + L`) | Instantly locks or unlocks keyboard input. |
| **Control Center Popover** | Menu Bar Icon | Switch monitors, themes, modes, audio, and view live session tap count. |
| **Live Display Switch** | Popover → *Playground Display* | Click any connected monitor to target or move the live playground. |
| **Settings** | Popover → Gear / *Settings…* | Configure Launch at Login, audio preview, gentle motion, and permission diagnostics. |
| **Quit** | Popover → *Quit BabyLock* | Exits cleanly and tears down the global event tap. |

---

## Installation & Build

BabyLock requires **macOS 14.0 (Sonoma)** or later and Xcode 15+ / Command Line Tools.

### Build from source

```bash
git clone https://github.com/nithesh1992/BabyLock.git && cd BabyLock
./build.sh
```

The build script:
1. Builds `RenderIcon` and `BabyLock` in release mode via Swift Package Manager (`Package.swift`).
2. Renders the 1024px procedural icon and packs `AppIcon.icns`.
3. Signs `BabyLock.app` with an ad-hoc signature pinned to `com.nithesh.babylock` so macOS **Accessibility permissions persist across rebuilds**.
4. Installs the app directly into `~/Applications/BabyLock.app` (pass `./build.sh --no-install` to build into `build/BabyLock.app` only).

### Develop & Test in Xcode or Terminal

```bash
swift test        # Run BabyLockCore unit tests
open Package.swift # Open directly in Xcode with full SwiftUI previews
```

### Required macOS Permissions

Because BabyLock intercepts system-wide keyboard events to protect your apps, macOS requires two standard permissions:

1. **Accessibility (`System Settings → Privacy & Security → Accessibility`)**: Allows BabyLock to create the global `CGEventTap` to intercept and swallow keystrokes.
2. **Input Monitoring (`System Settings → Privacy & Security → Input Monitoring`)**: Required by modern macOS versions to inspect key event types.

BabyLock guides you with live status indicators directly inside the menu bar popover and Settings window, and also alerts you if another app temporarily enables macOS **Secure Keyboard Entry**.

---

## Architecture

```text
BabyLock/
├── Package.swift                             # SwiftPM manifest (macOS 14+, Swift 5.9+)
├── Info.plist                                # Bundle config (LSUIElement agent, macOS 14.0+)
├── build.sh                                  # SwiftPM release build, vector icon generation, codesign, install
├── Sources/
│   ├── BabyLockArt/
│   │   └── Art.swift                         # Pure procedural CoreGraphics artwork (app icon & status item)
│   ├── BabyLockCore/
│   │   ├── Models/                           # Pure testable models: AppSettings, PlaygroundTheme, PlaygroundMode,
│   │   │                                     # SoundStyle, DisplayInfo/DisplayResolver, KeyEventParser
│   │   └── Playground/
│   │       └── PlaygroundEngine.swift        # Bounded 60/120Hz particle, ripple, sparkle, and backdrop simulation
│   └── BabyLock/
│       ├── BabyLockApp.swift                 # @main SwiftUI App + MenuBarExtra(.window) + lifecycle bridge
│       ├── Services/                         # AppController, KeyboardInterceptor, DisplayManager,
│       │                                     # SoundEngine, LoginItemManager
│       ├── Playground/                       # Thin non-activating NSPanel + SwiftUI Canvas PlaygroundView
│       └── Views/                            # MenuBarPopoverView, DisplayPickerSection, PermissionBannerView,
│                                             # SettingsView, SettingsWindowController
├── Tools/
│   └── render-icon/main.swift                # Safe CLI utility rendering AppIcon.png and menu previews
├── Tests/
│   └── BabyLockCoreTests/                    # XCTest suite covering parser, displays, settings, and engine
└── assets/
    └── icon.png                              # 1024x1024 rendered app icon
```

- **SwiftUI First, AppKit Where Needed**: Menu bar control center (`MenuBarExtra(.window)`), Settings window, and GPU-accelerated playground rendering (`TimelineView` + `Canvas`) are built in SwiftUI with `@Observable` state. AppKit is kept strictly to the minimal boundaries macOS requires: the `.nonactivatingPanel` `.screenSaver`-level `NSPanel`, `FirstMouseHostingView`, and `CGEventTap`.
- **Cleanly Testable Core**: Pure domain logic (`KeyEventParser`, `DisplayResolver`, `AppSettings`, `PlaygroundEngine`) lives in `BabyLockCore` with zero UI framework dependencies, backed by `XCTest` unit tests and macOS GitHub Actions CI.

---

## License

MIT. See [LICENSE](LICENSE).
