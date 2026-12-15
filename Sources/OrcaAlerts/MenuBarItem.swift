import AppKit

@MainActor
func makeMenuBarItem() -> NSStatusItem {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    item.button?.image = NSImage(systemSymbolName: "bubble.left.fill", accessibilityDescription: "OrcaAlerts")

    let menu = NSMenu()
    let quit = NSMenuItem(title: "Quit OrcaAlerts", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    quit.target = NSApp
    menu.addItem(quit)
    item.menu = menu
    return item
}
