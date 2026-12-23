import AppKit
import XCTest
@testable import PokeTokenBar

/// The app has no visible main menu, so a missing Edit menu shows up only as ⌘V doing nothing.
/// Key events go through `performKeyEquivalent`, the same call AppKit makes for a real key press;
/// a spy target keeps the tests off the user's clipboard and independent of window focus.
@MainActor
final class EditMenuTests: XCTestCase {
    private final class Spy: NSObject, NSMenuItemValidation {
        var received: [String] = []
        @objc func undo(_ sender: Any?) { received.append("undo") }
        @objc func redo(_ sender: Any?) { received.append("redo") }
        @objc func cut(_ sender: Any?) { received.append("cut") }
        @objc func copy(_ sender: Any?) { received.append("copy") }
        @objc func paste(_ sender: Any?) { received.append("paste") }
        @objc func selectAll(_ sender: Any?) { received.append("selectAll") }
        func validateMenuItem(_ menuItem: NSMenuItem) -> Bool { true }
    }

    func testInstallAddsWorkingShortcutsToTheMainMenu() throws {
        _ = NSApplication.shared
        let previous = NSApp.mainMenu
        defer { NSApp.mainMenu = previous }
        // What SwiftUI leaves behind for `_EmptyScene`: a main menu with only a View item.
        let existing = NSMenu()
        existing.addItem(withTitle: "View", action: nil, keyEquivalent: "")
        NSApp.mainMenu = existing

        EditMenu.install()

        let main = try XCTUnwrap(NSApp.mainMenu)
        XCTAssertEqual(main.items.first?.title, "View", "existing menus must be kept")
        let edit = try XCTUnwrap(main.items.last?.submenu)
        let spy = Spy()
        for item in edit.items where !item.isSeparatorItem && item.action != nil { item.target = spy }

        // (character, ANSI key code, modifiers) as a real key press reports them.
        let presses: [(String, UInt16, NSEvent.ModifierFlags)] = [
            ("v", 9, .command), ("c", 8, .command), ("x", 7, .command), ("a", 0, .command),
            ("z", 6, .command), ("Z", 6, [.command, .shift]),
        ]
        for (key, code, modifiers) in presses {
            XCTAssertTrue(main.performKeyEquivalent(with: try keyDown(key, code, modifiers)), "\(key) must be handled")
        }
        XCTAssertEqual(spy.received, ["paste", "copy", "cut", "selectAll", "undo", "redo"])
    }

    /// A fixed target would bypass the focused field, so every item must use the responder chain.
    func testItemsGoToTheFocusedField() {
        for item in EditMenu.build().items { XCTAssertNil(item.target, item.title) }
    }

    private func keyDown(_ key: String, _ code: UInt16, _ modifiers: NSEvent.ModifierFlags) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: 0,
            context: nil, characters: key, charactersIgnoringModifiers: key,
            isARepeat: false, keyCode: code))
    }
}
