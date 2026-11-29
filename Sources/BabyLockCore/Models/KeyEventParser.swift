import CoreGraphics
import Foundation

/// Pure keyboard event classification and character-to-visual helpers.
public enum KeyEventParser {
    /// Hardware ANSI keycode for `L` (`kVK_ANSI_L` = 0x25 = 37).
    public static let toggleShortcutKeyCode: Int64 = 37

    /// Raw `CGEventType` value for `NX_SYSDEFINED` (hardware media, brightness, and auxiliary events).
    public static let nxSystemDefinedRawValue: UInt32 = 14

    /// `NSEvent.EventSubtype` raw value for `NX_SUBTYPE_AUX_CONTROL_BUTTONS` (volume/brightness/media keys).
    public static let auxControlButtonsSubtype: Int16 = 8

    /// Modifiers evaluated when matching the global lock/unlock shortcut.
    /// CapsLock, Fn, and NumPad flags are intentionally ignored so they never break unlocking.
    public static let relevantModifierMask: CGEventFlags = [
        .maskControl,
        .maskAlternate,
        .maskCommand,
        .maskShift
    ]

    /// Required modifiers for the `⌃⌥⌘L` toggle shortcut.
    public static let toggleModifierMask: CGEventFlags = [
        .maskControl,
        .maskAlternate,
        .maskCommand
    ]

    /// Returns `true` when the keystroke matches `⌃⌥⌘L` (ignoring CapsLock / Fn, rejecting Shift).
    public static func isToggleShortcut(keyCode: Int64, flags: CGEventFlags) -> Bool {
        keyCode == toggleShortcutKeyCode && flags.intersection(relevantModifierMask) == toggleModifierMask
    }

    /// Extracts a single uppercase alphanumeric character suitable for display on the playground.
    public static func extractDisplayCharacter(from text: String?) -> String? {
        guard let text else { return nil }
        for char in text.uppercased() {
            if char.isLetter || char.isNumber {
                return String(char)
            }
        }
        return nil
    }

    /// Returns a cheerful A-to-Z or 0-to-9 companion emoji for phonics/learning play.
    public static func alphabetCompanionEmoji(for character: String) -> String? {
        guard let key = extractDisplayCharacter(from: character) else { return nil }
        return alphabetMap[key]
    }

    private static let alphabetMap: [String: String] = [
        "A": "🍎", "B": "🐻", "C": "🐱", "D": "🐶", "E": "🐘",
        "F": "🐸", "G": "🦒", "H": "🐴", "I": "🍦", "J": "🪼",
        "K": "🐨", "L": "🦁", "M": "🐵", "N": "🪺", "O": "🐙",
        "P": "🐼", "Q": "👑", "R": "🚀", "S": "⭐️", "T": "🐢",
        "U": "🦄", "V": "🎻", "W": "🐳", "X": "🎸", "Y": "🧶",
        "Z": "🦓",
        "0": "🫧", "1": "⭐️", "2": "🐥", "3": "🎈", "4": "🍀",
        "5": "🖐️", "6": "🐞", "7": "🌈", "8": "🐙", "9": "🚀"
    ]
}
