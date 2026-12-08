import KeyboardShortcuts
import XCTest
@testable import PokeTokenBar

/// The global shortcut has no unit-testable path: Carbon's `RegisterEventHotKey` fires only on real
/// key presses, so a dropped registration or a removed recorder row degrades silently — the feature
/// simply stops working with nothing red. Pin both ends of the wiring by source, the same way
/// `LanguageSurfaceRegressionTests` pins other non-rendering surfaces.
final class GlobalShortcutWiringTests: XCTestCase {
    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    func testShortcutIsRegisteredAtLaunch() throws {
        let app = try Self.source("Sources/PokeTokenBar/PokeTokenBarApp.swift")
        XCTAssertTrue(app.contains("KeyboardShortcuts.onKeyUp(for: .toggleFloatingPet)"),
                      "a shortcut the app never registers is a dead recorder in Settings")
    }

    func testSettingsExposesARecorderForTheSameName() throws {
        let settings = try Self.source("Sources/PokeTokenBar/UI/SettingsView.swift")
        XCTAssertTrue(settings.contains("KeyboardShortcuts.Recorder(for: .toggleFloatingPet)"),
                      "the launch-time handler is inert until the user can record a key")
    }

    /// `KeyboardShortcuts` stores the shortcut under the name's raw value — renaming it silently
    /// drops every saved shortcut, so the string is part of the persisted format.
    func testShortcutNameStaysBackwardCompatible() {
        XCTAssertEqual(KeyboardShortcuts.Name.toggleFloatingPet.rawValue, "toggleFloatingPet")
    }
}
