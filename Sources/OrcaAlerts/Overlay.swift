import AppKit
import BubbleModel
import SwiftUI

@MainActor @Observable
final class BubbleStore {
    var bubbles: [Bubble] = []
}

struct OverlayView: View {
    let store: BubbleStore

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            ForEach(store.bubbles) { bubble in
                Text(bubble.worktreeName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
}

@MainActor
func makeOverlayPanel(store: BubbleStore) -> NSPanel {
    let size = NSSize(width: 320, height: 480)
    let panel = NSPanel(
        contentRect: NSRect(origin: .zero, size: size),
        styleMask: [.borderless, .nonactivatingPanel],
        backing: .buffered,
        defer: false
    )
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.ignoresMouseEvents = true
    panel.contentView = NSHostingView(rootView: OverlayView(store: store))

    if let menuBarScreen = NSScreen.screens.first {
        let visible = menuBarScreen.visibleFrame
        panel.setFrameOrigin(NSPoint(x: visible.maxX - size.width, y: visible.minY))
    }
    return panel
}
