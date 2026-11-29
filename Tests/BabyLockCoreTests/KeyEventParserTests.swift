import BabyLockCore
import CoreGraphics
import XCTest

final class KeyEventParserTests: XCTestCase {
    func testToggleShortcutMatchesExactModifiers() {
        let flags: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand]
        XCTAssertTrue(KeyEventParser.isToggleShortcut(keyCode: KeyEventParser.toggleShortcutKeyCode, flags: flags))
    }

    func testToggleShortcutToleratesCapsLockAndFnFlags() {
        let flags: CGEventFlags = [
            .maskControl,
            .maskAlternate,
            .maskCommand,
            .maskAlphaShift,
            .maskSecondaryFn
        ]
        XCTAssertTrue(KeyEventParser.isToggleShortcut(keyCode: KeyEventParser.toggleShortcutKeyCode, flags: flags))
    }

    func testToggleShortcutRejectsExtraShiftModifier() {
        let flags: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand, .maskShift]
        XCTAssertFalse(KeyEventParser.isToggleShortcut(keyCode: KeyEventParser.toggleShortcutKeyCode, flags: flags))
    }

    func testToggleShortcutRejectsWrongKeyCodeOrMissingModifier() {
        let flags: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand]
        XCTAssertFalse(KeyEventParser.isToggleShortcut(keyCode: 0, flags: flags))
        XCTAssertFalse(KeyEventParser.isToggleShortcut(keyCode: KeyEventParser.toggleShortcutKeyCode, flags: [.maskCommand]))
    }

    func testExtractDisplayCharacterUppercasesLettersAndNumbers() {
        XCTAssertEqual(KeyEventParser.extractDisplayCharacter(from: "a"), "A")
        XCTAssertEqual(KeyEventParser.extractDisplayCharacter(from: "7"), "7")
        XCTAssertEqual(KeyEventParser.extractDisplayCharacter(from: "  b "), "B")
        XCTAssertNil(KeyEventParser.extractDisplayCharacter(from: " "))
        XCTAssertNil(KeyEventParser.extractDisplayCharacter(from: "!?"))
        XCTAssertNil(KeyEventParser.extractDisplayCharacter(from: nil))
    }

    func testAlphabetCompanionEmojiCoversFullAlphabetAndDigits() {
        for scalar in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789" {
            let emoji = KeyEventParser.alphabetCompanionEmoji(for: String(scalar))
            XCTAssertNotNil(emoji, "Expected companion emoji for \(scalar)")
        }
        XCTAssertEqual(KeyEventParser.alphabetCompanionEmoji(for: "a"), "🍎")
        XCTAssertNil(KeyEventParser.alphabetCompanionEmoji(for: "!"))
    }
}
