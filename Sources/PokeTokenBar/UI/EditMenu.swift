import AppKit

/// The standard Edit menu, installed only for its keyboard shortcuts.
///
/// AppKit delivers ⌘V, ⌘C, ⌘X, ⌘A and ⌘Z to a text field through the main menu's key equivalents.
/// `_EmptyScene` leaves that menu without an Edit submenu, so the shortcuts did nothing in any of the
/// app's text fields. An accessory app never shows its main menu, so the titles stay out of
/// `Localization`.
@MainActor
enum EditMenu {
    static func install() {
        let mainMenu = NSApp.mainMenu ?? NSMenu()
        let item = NSMenuItem()
        item.submenu = build()
        mainMenu.addItem(item)
        NSApp.mainMenu = mainMenu
    }

    /// Items have no target, so each action goes to the focused text field's editor.
    static func build() -> NSMenu {
        let menu = NSMenu(title: "Edit")
        menu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        menu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")   // uppercase = ⇧⌘Z
        menu.addItem(.separator())
        menu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        menu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        menu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        menu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        return menu
    }
}
