import AppKit
import BubbleModel
import ServiceManagement

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
// macOS also registers a bare executable as a login item, so only the installed bundle registers.
if Bundle.main.bundleURL.pathExtension == "app" {
    try? SMAppService.mainApp.register()
}

let store = BubbleStore()
let placement = OverlayPlacement()
let panel = makeOverlayPanel(store: store, placement: placement)
panel.orderFrontRegardless()
let menuBarItem = MenuBarItem(placement: placement, panel: panel)

var model = BubbleModel()
var isPolling = false

Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
    MainActor.assumeIsolated {
        guard !isPolling else { return }
        isPolling = true
        Task { @MainActor in
            store.bubbles = model.update(with: await OrcaClient.fetchSnapshot())
            isPolling = false
        }
    }
}

app.run()
