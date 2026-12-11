import AppKit
import SwiftUI

/// Desktop showcase: Pokémon picked in the Pokédex stand on the desktop as small extra pets,
/// one borderless panel each, next to (and independent of) the floating pet.
/// - Drag moves a pet; its spot is remembered per species and form.
/// - Click opens the popover; right-click offers "Remove from desktop" and "Open".
/// - Energy: like the floating pet, hosting trees are released while the display sleeps,
///   and Low Power Mode rebuilds the sprites without animation.
@MainActor
final class ShowcaseController: NSObject {
    private let store: UsageStore
    private let companion: CompanionStore
    private let defaults: UserDefaults
    private let onOpenPopover: (() -> Void)?
    private var panels: [String: NSPanel] = [:]
    /// What each panel was built for; a change rebuilds its content.
    private var built: [String: Built] = [:]
    private var displayAwake = true
    private var powerObserver: NSObjectProtocol?

    private struct Built: Equatable {
        let subject: CompanionStore.ShowcaseSubject
        let animated: Bool
        let size: Double
        let frameFloor: TimeInterval
        let language: AppLanguage
    }

    /// Saved pet origins, keyed by `ShowcaseEntry.key` → [x, y].
    static let originsKey = "showcaseOrigins"
    /// Gap between neighbouring default slots, and between the slots and the floating pet's default spot.
    static let slotGap: CGFloat = 16
    static let screenInset: CGFloat = 24

    init(store: UsageStore, companion: CompanionStore, defaults: UserDefaults = .standard,
         onOpenPopover: (() -> Void)? = nil) {
        self.store = store
        self.companion = companion
        self.defaults = defaults
        self.onOpenPopover = onOpenPopover
        super.init()
        observe()
        powerObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.NSProcessInfoPowerStateDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.sync() }
        }
        sync()
    }

    func setDisplayAwake(_ awake: Bool) {
        displayAwake = awake
        sync()
    }

    private func observe() {
        withObservationTracking {
            _ = companion.showcaseSubjects
            _ = companion.language
            _ = store.floatingPetSize
            _ = store.animationQuality
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.sync()
                self.observe()
            }
        }
    }

    private func sync() {
        let subjects = displayAwake ? companion.showcaseSubjects : []
        let wanted = Set(subjects.map(\.key))
        for key in panels.keys where !wanted.contains(key) { close(key) }

        let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        let size = store.floatingPetSize
        for (slot, subject) in subjects.enumerated() {
            let p = panels[subject.key] ?? makePanel()
            panels[subject.key] = p
            let want = Built(subject: subject,
                             animated: FloatingPetController.shouldAnimate(lowPower: lowPower),
                             size: size,
                             frameFloor: store.animationQuality.effectiveFrameFloor(lowPower: lowPower),
                             language: companion.language)
            if p.contentView == nil || built[subject.key] != want {
                p.contentView = makeHostingView(for: want)
                built[subject.key] = want
            }
            p.setFrame(frame(for: subject.key, slot: slot, petSize: CGFloat(size)), display: true)
            p.orderFrontRegardless()
        }
    }

    private func close(_ key: String) {
        guard let p = panels.removeValue(forKey: key) else { return }
        built[key] = nil
        p.orderOut(nil)
        p.contentView = nil
    }

    private func makeHostingView(for built: Built) -> ShowcaseHostingView {
        let subject = built.subject
        let hosting = ShowcaseHostingView(rootView: AnyView(
            ShowcasePetView(subject: subject, size: CGFloat(built.size), animated: built.animated,
                            minFrameDelay: built.frameFloor)))
        let l = L(built.language)
        hosting.toolTip = companion.showcaseName(subject)
        hosting.setAccessibilityLabel(companion.showcaseName(subject))
        hosting.removeTitle = l.showcaseRemove
        hosting.openTitle = l.floatingPetMenuOpen
        hosting.onClick = { [weak self] in self?.onOpenPopover?() }
        hosting.onOpen = { [weak self] in self?.onOpenPopover?() }
        hosting.onRemove = { [weak self] in self?.companion.removeFromShowcase(key: subject.key) }
        hosting.onDragEnd = { [weak self] origin in self?.saveOrigin(origin, key: subject.key) }
        return hosting
    }

    // MARK: Placement

    private func frame(for key: String, slot: Int, petSize: CGFloat) -> NSRect {
        let size = NSSize(width: petSize, height: petSize)
        let visible = NSScreen.main?.visibleFrame
        var frame = NSRect(origin: savedOrigin(key: key)
                           ?? Self.defaultOrigin(slot: slot, petSize: petSize, visibleFrame: visible),
                           size: size)
        if !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(frame) }) {
            frame.origin = Self.defaultOrigin(slot: slot, petSize: petSize, visibleFrame: visible)
        }
        return frame
    }

    /// Default spots line up along the bottom edge, right to left, starting one slot to the left of
    /// the floating pet's default spot (bottom-right corner) so neither covers the other.
    static func defaultOrigin(slot: Int, petSize: CGFloat, visibleFrame: NSRect?) -> NSPoint {
        guard let visible = visibleFrame else {
            return NSPoint(x: 120 + CGFloat(slot) * (petSize + slotGap), y: 120)
        }
        let step = petSize + slotGap
        let x = visible.maxX - screenInset - petSize - step * CGFloat(slot + 1)
        return NSPoint(x: max(visible.minX + screenInset, x), y: visible.minY + screenInset)
    }

    private func savedOrigin(key: String) -> NSPoint? {
        guard let all = defaults.dictionary(forKey: Self.originsKey),
              let xy = all[key] as? [Double], xy.count == 2,
              xy.allSatisfy(\.isFinite) else { return nil }
        return NSPoint(x: xy[0], y: xy[1])
    }

    func saveOrigin(_ origin: NSPoint, key: String) {
        var all = defaults.dictionary(forKey: Self.originsKey) ?? [:]
        all[key] = [Double(origin.x), Double(origin.y)]
        defaults.set(all, forKey: Self.originsKey)
    }

    private func makePanel() -> NSPanel {
        let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 96, height: 96),
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.isMovableByWindowBackground = false
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.becomesKeyOnlyIfNeeded = true
        p.allowsToolTipsWhenApplicationIsInactive = true
        p.animationBehavior = .none
        return p
    }
}

/// One showcase pet: just the sprite. No bubbles, hearts or agent reactions — those belong to the partner.
@MainActor
struct ShowcasePetView: View {
    let subject: CompanionStore.ShowcaseSubject
    let size: CGFloat
    var animated = true
    var minFrameDelay: TimeInterval = 0
    /// Injectable so render tests stay offline and away from the real sprite cache.
    var spriteStore: SpriteStore = .shared

    var body: some View {
        SpriteView(speciesID: subject.speciesID, size: size, animated: animated, shiny: subject.isShiny,
                   minFrameDelay: minFrameDelay, spriteStore: spriteStore, form: subject.form)
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

/// Drag to move, click to open, right-click (or control-click) for the menu.
final class ShowcaseHostingView: NSHostingView<AnyView> {
    var onClick: (() -> Void)?
    var onOpen: (() -> Void)?
    var onRemove: (() -> Void)?
    /// The panel origin after a drag, to be remembered.
    var onDragEnd: ((NSPoint) -> Void)?
    var removeTitle = ""
    var openTitle = ""

    private var mouseDownScreen: NSPoint?
    private var originAtDown: NSPoint?
    private var didDrag = false

    override var mouseDownCanMoveWindow: Bool { false }

    override func mouseDown(with event: NSEvent) {
        if event.modifierFlags.contains(.control) {
            showContextMenu(event)
            return
        }
        mouseDownScreen = NSEvent.mouseLocation
        originAtDown = window?.frame.origin
        didDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window, let start = mouseDownScreen, let origin = originAtDown else { return }
        let now = NSEvent.mouseLocation
        if !FloatingPetController.isClick(from: start, to: now) { didDrag = true }
        window.setFrameOrigin(NSPoint(x: origin.x + (now.x - start.x), y: origin.y + (now.y - start.y)))
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            mouseDownScreen = nil
            originAtDown = nil
            didDrag = false
        }
        guard let start = mouseDownScreen else { return }
        if didDrag {
            if let origin = window?.frame.origin { onDragEnd?(origin) }
        } else if FloatingPetController.isClick(from: start, to: NSEvent.mouseLocation) {
            onClick?()
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        showContextMenu(event)
    }

    private func showContextMenu(_ event: NSEvent) {
        NSApp.activate(ignoringOtherApps: true)
        let menu = NSMenu(title: "")
        menu.autoenablesItems = false
        let open = menu.addItem(withTitle: openTitle, action: #selector(handleOpen(_:)), keyEquivalent: "")
        open.target = self
        let remove = menu.addItem(withTitle: removeTitle, action: #selector(handleRemove(_:)), keyEquivalent: "")
        remove.target = self
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    @objc func handleOpen(_ sender: Any?) { onOpen?() }
    @objc func handleRemove(_ sender: Any?) { onRemove?() }
}
