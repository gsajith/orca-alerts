import AppKit

/// Owns the menu bar icon and rebuilds its menu each time it opens, so the display list matches what's attached.
@MainActor
final class MenuBarItem: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let placement: OverlayPlacement
    private let panel: NSPanel

    init(placement: OverlayPlacement, panel: NSPanel) {
        self.placement = placement
        self.panel = panel
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "bubble.left.fill", accessibilityDescription: "OrcaAlerts")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let corners = NSMenu()
        for corner in OverlayCorner.allCases {
            let item = NSMenuItem(title: corner.title, action: #selector(chooseCorner(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = corner.rawValue
            item.state = corner == placement.corner ? .on : .off
            corners.addItem(item)
        }
        menu.addItem(withTitle: "Corner", action: nil, keyEquivalent: "").submenu = corners

        let displays = NSMenu()
        for screen in NSScreen.screens {
            let item = NSMenuItem(title: screen.localizedName, action: #selector(chooseDisplay(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = screen
            item.state = screen == placement.screen ? .on : .off
            displays.addItem(item)
        }
        menu.addItem(withTitle: "Display", action: nil, keyEquivalent: "").submenu = displays

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit OrcaAlerts", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
    }

    @objc private func chooseCorner(_ sender: NSMenuItem) {
        guard let corner = (sender.representedObject as? String).flatMap(OverlayCorner.init) else { return }
        placement.choose(corner: corner)
        placement.snap(panel)
    }

    @objc private func chooseDisplay(_ sender: NSMenuItem) {
        guard let screen = sender.representedObject as? NSScreen else { return }
        placement.choose(display: screen)
        placement.snap(panel)
    }
}
