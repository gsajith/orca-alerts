import AppKit
import BubbleModel
import SwiftUI

@MainActor @Observable
final class BubbleStore {
    var bubbles: [Bubble] = []
}

struct OverlayView: View {
    let store: BubbleStore
    let panel: NSPanel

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
        .modifier(DragsPanel(panel: panel))
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }
}

/// Follows the pointer on screen, because a drag gesture's own translation is measured inside the panel that the drag moves.
struct DragsPanel: ViewModifier {
    let panel: NSPanel
    @State private var start: (panelOrigin: NSPoint, pointer: NSPoint)?

    func body(content: Content) -> some View {
        content.gesture(
            DragGesture(minimumDistance: 3)
                .onChanged { drag in
                    let pointer = NSEvent.mouseLocation
                    let start = start ?? (
                        panel.frame.origin,
                        NSPoint(x: pointer.x - drag.translation.width, y: pointer.y + drag.translation.height)
                    )
                    self.start = start
                    panel.setFrameOrigin(NSPoint(
                        x: start.panelOrigin.x + pointer.x - start.pointer.x,
                        y: start.panelOrigin.y + pointer.y - start.pointer.y
                    ))
                }
                .onEnded { _ in
                    start = nil
                    SavedOverlayOrigin.value = panel.frame.origin
                }
        )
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
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.ignoresMouseEvents = true
    panel.contentView = NSHostingView(rootView: OverlayView(store: store, panel: panel))

    if let saved = SavedOverlayOrigin.value,
       NSScreen.screens.contains(where: { $0.visibleFrame.intersects(NSRect(origin: saved, size: size)) }) {
        panel.setFrameOrigin(saved)
    } else if let menuBarScreen = NSScreen.screens.first {
        let visible = menuBarScreen.visibleFrame
        panel.setFrameOrigin(NSPoint(x: visible.maxX - size.width, y: visible.minY))
    }
    return panel
}

/// NSWindow's frame autosave restores the Overlay onto the wrong display when several are attached,
/// so the app keeps the dragged origin itself.
enum SavedOverlayOrigin {
    private static let key = "OverlayOrigin"

    static var value: NSPoint? {
        get { UserDefaults.standard.string(forKey: key).map(NSPointFromString) }
        set { UserDefaults.standard.set(newValue.map(NSStringFromPoint), forKey: key) }
    }
}
