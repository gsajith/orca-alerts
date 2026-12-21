import AppKit
import BubbleModel
import SwiftUI

@MainActor @Observable
final class BubbleStore {
    var bubbles: BubbleStack = .empty
    var bubbleFrames: [Bubble.ID: CGRect] = [:]
}

struct OverlayView: View {
    let store: BubbleStore
    let placement: OverlayPlacement
    let panel: NSPanel
    let backdrop: Backdrop

    /// The longest-Waiting Agent sits nearest the corner, so a stack growing up from a bottom corner is drawn reversed.
    private var bubblesFromTop: [Bubble] {
        placement.corner.isTop ? Array(store.bubbles) : store.bubbles.reversed()
    }

    var body: some View {
        VStack(alignment: placement.corner.isLeft ? .leading : .trailing, spacing: 8) {
            if !placement.corner.isTop { overflowBubble }
            ForEach(bubblesFromTop) { bubble in
                HStack(spacing: 10) {
                    CharacterView()
                    VStack(alignment: .leading, spacing: 2) {
                        Text(bubble.worktreeName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.primary)
                        if let snippet = bubble.snippet {
                            Text(snippet)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .truncationMode(.tail)
                        }
                    }
                    .frame(maxWidth: 220, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .liquidGlass(backdrop, cornerRadius: 28)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                    store.bubbleFrames[bubble.id] = frame
                }
                .onDisappear { store.bubbleFrames[bubble.id] = nil }
                .onTapGesture {
                    Task { await OrcaClient.open(bubble.clickTarget) }
                }
                .modifier(Bob())
                .transition(.asymmetric(insertion: .scale(scale: 0.5).combined(with: .opacity), removal: .opacity.animation(.easeOut(duration: 0.4))))
            }
            if placement.corner.isTop { overflowBubble }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: store.bubbles)
        .onChange(of: store.bubbles.isEmpty, initial: true) { _, isEmpty in
            backdrop.setCapturing(!isEmpty)
        }
        .modifier(DragsPanel(panel: panel))
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: placement.corner.alignment)
    }

    @ViewBuilder
    private var overflowBubble: some View {
        if store.bubbles.overflowCount > 0 {
            Text("+\(store.bubbles.overflowCount)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .liquidGlass(backdrop, cornerRadius: .infinity)
                .transition(.scale(scale: 0.5).combined(with: .opacity))
        }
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
func makeOverlayPanel(store: BubbleStore, placement: OverlayPlacement) -> NSPanel {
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
    let backdrop = Backdrop()
    backdrop.follow(panel)
    let hostingView = NSHostingView(rootView: OverlayView(store: store, placement: placement, panel: panel, backdrop: backdrop))
    panel.contentView = hostingView
    takeMouseEventsOnlyOverBubbles(panel: panel, hostingView: hostingView, store: store)

    if let saved = SavedOverlayOrigin.value,
       NSScreen.screens.contains(where: { $0.visibleFrame.intersects(NSRect(origin: saved, size: size)) }) {
        panel.setFrameOrigin(saved)
    } else {
        placement.snap(panel)
    }
    // A dragged position belongs to the old set of displays, so the Overlay goes back to its corner when
    // a display is added or removed. Other screen changes, like scaling or waking, keep the position.
    var displays = Set(NSScreen.screens.compactMap(\.displayID))
    NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in
        MainActor.assumeIsolated {
            let current = Set(NSScreen.screens.compactMap(\.displayID))
            guard current != displays else { return }
            displays = current
            placement.snap(panel)
        }
    }
    return panel
}

/// A window takes clicks on its transparent pixels too, so the Overlay lets clicks through
/// by ignoring mouse events everywhere except while the pointer is over a Bubble.
@MainActor
private func takeMouseEventsOnlyOverBubbles(panel: NSPanel, hostingView: NSView, store: BubbleStore) {
    Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { _ in
        MainActor.assumeIsolated {
            let pointer = hostingView.convert(panel.convertPoint(fromScreen: NSEvent.mouseLocation), from: nil)
            panel.ignoresMouseEvents = !store.bubbleFrames.values.contains { $0.contains(pointer) }
        }
    }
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
