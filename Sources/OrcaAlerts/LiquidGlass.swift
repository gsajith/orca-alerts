import AppKit
import SwiftUI

/// Apple's Liquid Glass in the style that matches Notification Center. macOS bends and frosts what is behind the
/// Overlay itself, so the app never captures the screen.
@available(macOS 26, *)
private struct NotificationGlass: NSViewRepresentable {
    let cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSGlassEffectView {
        let glass = NSGlassEffectView()
        // The public styles are plainer. This one is private, so if a macOS update drops it the glass stays regular.
        if glass.responds(to: NSSelectorFromString("set_variant:")) {
            glass.setValue(9, forKey: "_variant")
        }
        return glass
    }

    func updateNSView(_ glass: NSGlassEffectView, context: Context) {
        glass.cornerRadius = cornerRadius
    }
}

extension View {
    @ViewBuilder
    func liquidGlass(cornerRadius: CGFloat) -> some View {
        if #available(macOS 26, *) {
            background(NotificationGlass(cornerRadius: cornerRadius))
        } else {
            background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius))
        }
    }
}
