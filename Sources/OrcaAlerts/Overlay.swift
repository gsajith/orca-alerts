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
                HStack(spacing: 10) {
                    CharacterView()
                    Text(bubble.worktreeName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                .modifier(Bob())
                .transition(.asymmetric(insertion: .scale(scale: 0.5).combined(with: .opacity), removal: .opacity.animation(.easeOut(duration: 0.4))))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: store.bubbles)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
}

struct Bob: ViewModifier {
    func body(content: Content) -> some View {
        TimelineView(.animation) { context in
            let seconds = context.date.timeIntervalSinceReferenceDate
            content.offset(y: 1.5 * sin(seconds * 2 * .pi / 2.8))
        }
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
