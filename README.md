<p align="center">
  <img src="assets/icon.png" alt="BabyLock Icon" width="160" height="160" />
</p>

# BabyLock

[![Platform: macOS](https://img.shields.io/badge/Platform-macOS-000000?style=flat-square&logo=apple)](https://www.apple.com/macos/)
[![Swift: 5.9+](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift)](https://swift.org/)
[![macOS: 14.0+ (Sonoma)](https://img.shields.io/badge/macOS-14.0%2B%20Sonoma-007AFF?style=flat-square)](https://www.apple.com/macos/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat-square)](LICENSE)

**Turn frantic keyboard smashes into colorful animations and gentle sounds — while keeping your work and open apps completely safe.**

BabyLock is a lightweight, native macOS menu-bar app built for work-from-home parents. When your toddler rushes over to "help" you type, BabyLock intercepts all keyboard input and transforms key mashing into a vibrant visual playground of floating letters, cheerful emojis, and soft sound effects on the display of your choice.

---

## Why BabyLock?

Like many parents working remotely, my desk is an irresistible playground for my toddler daughter. She loves running over to sit on my lap and enthusiastically smash whatever keyboard is in front of her. 

A standard keyboard-lock or screen-cleaner app just turns the display black or locks input silently, which immediately leads to confusion and tears. I looked into the classic **Baby Smash** app, but wanted something modern, native to macOS, and tailored to my exact multi-monitor desk setup.

---

## What BabyLock does

- **Swallows every keystroke.** Uses a low-level macOS event tap (`CGEventTap`) to capture and suppress `keyDown`, `keyUp`, and modifier keys before they ever reach your terminal, IDE, or Slack.
- **Blocks hardware media keys.** Swallows volume, mute, and display brightness keys (`NX_SYSDEFINED`), so rapid two-handed slapping won't crank your system volume to 100% or plunge your display into darkness.
- **Multi-monitor aware.** Choose which connected screen hosts the playground from the menu bar. Run the animations on an external monitor or your laptop display while keeping your main work display clear.
- **Non-activating window.** The playground is built as an `NSPanel.nonactivatingPanel` at `.screenSaver` level. Toddler clicks and drags on the playground will never steal window focus from your active apps.
- **Delightful visual playground.** Every keypress spawns a large, colorful emoji (🐶, 🐱, 🚀, 🦄, 🌈, ⚽️) or the typed letter itself, paired with expanding ripple rings and playful CoreAnimation physics over an ambient, shifting gradient.
- **Ambient idle animation.** If she stops typing to look around, gentle ambient floating shapes automatically spawn every 1.2 seconds to keep her engaged.
- **Ear-friendly audio.** Plays subtle system sound effects (`Pop`, `Tink`, `Purr`, `Bottle`, `Morse`, `Frog`) throttled to a minimum 150ms interval and capped at 35% volume — avoiding chaotic noise blasts. Can be toggled on/off instantly.
- **Instant parent toggle (`⌃⌥⌘L`).** Press `Control + Option + Command + L` to lock or unlock in a split second. Autorepeat is ignored so holding the keys down won't flip-flop the lock state.
- **Zero asset bloat & 100% code-drawn.** Under 500 lines of clean Swift. No bundled image assets or heavy frameworks — the 1024px app icon and dynamic menu bar icon (a baby girl with curls, a pink bow, and a lock status badge) are drawn procedurally in code with CoreGraphics.

---

## Quick Reference

| Action | Shortcut / Control | Description |
| :--- | :--- | :--- |
| **Toggle Lock** | `⌃⌥⌘L` (`Control + Option + Command + L`) | Instantly locks or unlocks keyboard input. |
| **Menu Bar Icon** | Status Item | Shows current lock state (smiling baby face / padlock). |
| **Select Display** | Menu Bar → *Lock keyboard, animate on:* | Selects which monitor renders the fullscreen playground. |
| **Toggle Sounds** | Menu Bar → *Sounds* | Toggles audio feedback on/off. |
| **Quit** | Menu Bar → *Quit BabyLock* | Exits the application and releases the event tap. |

---

## Installation & Build

BabyLock requires **macOS 14.0 (Sonoma)** or later and Xcode / Command Line Tools.

### Build from source

```bash
git clone https://github.com/nithesh1992/BabyLock.git && cd BabyLock
./build.sh
```

The build script:
1. Compiles the icon generator and renders the 1024px icon and `.icns` bundle directly from vector code.
2. Compiles `BabyLock` with `swiftc -O`.
3. Signs the app with an ad-hoc signature pinned to `com.nithesh.babylock` so macOS **Accessibility permissions persist across rebuilds** (avoiding constant permission prompts).
4. Installs the app directly into `~/Applications/BabyLock.app`.

### Required macOS Permissions

Because BabyLock intercepts system-wide keyboard events to protect your apps, macOS requires two standard permissions:

1. **Accessibility (`System Settings → Privacy & Security → Accessibility`)**: Allows BabyLock to create the global `CGEventTap` to intercept and swallow keystrokes.
2. **Input Monitoring (`System Settings → Privacy & Security → Input Monitoring`)**: Required by newer macOS versions to inspect key event types.

BabyLock will prompt you on first launch, or you can click **"Grant Accessibility access…"** directly from the menu bar item.

---

## Architecture

```text
BabyLock/
├── Info.plist              # Bundle config (macOS 14.0+, LSUIElement agent)
├── build.sh                # Clean build, vector icon generation, codesign, install
├── Sources/
│   ├── main.swift          # CGEventTap interceptor, Playground panel, menu-bar delegate
│   └── Art.swift           # Pure procedural CoreGraphics vector drawing (app icon & status item)
├── Tools/
│   └── render-icon/        # CLI utility to render AppIcon.png and .icns at build time
└── assets/
    └── icon.png            # 1024x1024 rendered app icon
```

- **Event Tap**: Uses `CGEvent.tapCreate` placed at `.headInsertEventTap` on the `.cgSessionEventTap` session. It swallows `keyDown`, `keyUp`, `flagsChanged`, and `NX_SYSDEFINED` events while locked.
- **Window Layering**: The playground is an `NSPanel` sitting at `.screenSaver` window level with `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]`, ensuring it stays pinned to the chosen display without creating a new Mission Control space.
- **Procedural Graphics**: All art lives in `Art.swift` as parameterized `NSBezierPath` drawings, keeping the repository tiny, inspectable, and completely self-contained.

---

## License

MIT. See [LICENSE](LICENSE).
