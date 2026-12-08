import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Global hotkey for the same action as the popover footer eye and both right-click menus:
    /// flip `floatingPetEnabled`.
    ///
    /// No `default`: a fresh install must not swallow a system-wide combination. The user records
    /// one in Settings → Floating Pet, which `KeyboardShortcuts` persists in `UserDefaults`.
    static let toggleFloatingPet = Self("toggleFloatingPet")
}
