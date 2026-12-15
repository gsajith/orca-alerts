import AppKit
import SwiftUI

enum OverlayCorner: String, CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight

    var title: String {
        switch self {
        case .topLeft: "Top Left"
        case .topRight: "Top Right"
        case .bottomLeft: "Bottom Left"
        case .bottomRight: "Bottom Right"
        }
    }

    var isTop: Bool { self == .topLeft || self == .topRight }
    var isLeft: Bool { self == .topLeft || self == .bottomLeft }

    var alignment: Alignment {
        switch self {
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        }
    }
}

/// The corner and display the Overlay snaps to. Bubbles grow away from the corner, wherever the Overlay is dragged.
@MainActor @Observable
final class OverlayPlacement {
    private static let cornerKey = "OverlayCorner"
    private static let displayKey = "OverlayDisplayID"

    private(set) var corner: OverlayCorner
    private(set) var displayID: CGDirectDisplayID?

    init() {
        corner = UserDefaults.standard.string(forKey: Self.cornerKey).flatMap(OverlayCorner.init) ?? .bottomRight
        displayID = (UserDefaults.standard.object(forKey: Self.displayKey) as? Int).map(CGDirectDisplayID.init)
    }

    /// The chosen display, or the one with the menu bar when the chosen display isn't attached.
    var screen: NSScreen? {
        NSScreen.screens.first { $0.displayID == displayID } ?? NSScreen.screens.first
    }

    func choose(corner: OverlayCorner) {
        self.corner = corner
        UserDefaults.standard.set(corner.rawValue, forKey: Self.cornerKey)
    }

    func choose(display: NSScreen) {
        displayID = display.displayID
        UserDefaults.standard.set(display.displayID.map { Int($0) }, forKey: Self.displayKey)
    }

    func snap(_ panel: NSPanel) {
        guard let visible = screen?.visibleFrame else { return }
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(
            x: corner.isLeft ? visible.minX : visible.maxX - size.width,
            y: corner.isTop ? visible.maxY - size.height : visible.minY
        ))
        SavedOverlayOrigin.value = nil
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }
}
