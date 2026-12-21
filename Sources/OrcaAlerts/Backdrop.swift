import AppKit
import ScreenCaptureKit

/// The screen behind the Overlay, captured live so the Bubbles' glass can bend it.
/// Capturing needs Screen Recording permission. Without it, `frame` stays nil.
@MainActor @Observable
final class Backdrop {
    struct Frame {
        let image: CGImage
        let scale: CGFloat
        /// Where the image's top left corner sits, measured from the Overlay's top left corner.
        let origin: CGPoint

        var size: CGSize { CGSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale) }
    }

    private(set) var frame: Frame?

    @ObservationIgnored private weak var panel: NSPanel?
    @ObservationIgnored private var stream: SCStream?
    @ObservationIgnored private var displayID: CGDirectDisplayID?
    @ObservationIgnored private var isWanted = false
    @ObservationIgnored private var isSyncing = false
    @ObservationIgnored private var needsSync = false
    @ObservationIgnored private var hasAskedForAccess = false
    /// The glass rim shows what lies up to this far past a Bubble's edge, so the capture reaches past the Overlay.
    private static let margin: CGFloat = 64
    @ObservationIgnored private var captureOrigin: CGPoint = .zero
    @ObservationIgnored private lazy var receiver = FrameReceiver(
        onFrame: { [weak self] stream, image, scale in
            Task { @MainActor in
                // Frames already in flight when capture stops arrive after it.
                guard let self, self.stream.map(ObjectIdentifier.init) == stream else { return }
                self.frame = Frame(image: image, scale: scale, origin: self.captureOrigin)
            }
        },
        onStop: { [weak self] stream in
            Task { @MainActor in
                guard let self, self.stream.map(ObjectIdentifier.init) == stream else { return }
                self.stream = nil
                self.frame = nil
                await self.sync()
            }
        }
    )

    func follow(_ panel: NSPanel) {
        self.panel = panel
        NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.panelMoved() }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.panelMoved() }
        }
    }

    /// Captures only while there are Bubbles to draw, so macOS shows its screen recording indicator only then.
    func setCapturing(_ wanted: Bool) {
        isWanted = wanted
        Task { await sync() }
    }

    /// Starts or stops capture until it matches `isWanted` and the panel's display. Calls made while one runs
    /// make it check again before it returns. A start that fails is not retried until the next call.
    private func sync() async {
        guard !isSyncing else {
            needsSync = true
            return
        }
        isSyncing = true
        defer { isSyncing = false }
        var hasTriedStart = false
        while true {
            needsSync = false
            let isOnPanelDisplay = panel?.screen?.displayID == displayID
            if let stream, !isWanted || !isOnPanelDisplay {
                self.stream = nil
                frame = nil
                try? await stream.stopCapture()
                hasTriedStart = false
            } else if isWanted, stream == nil, !hasTriedStart {
                hasTriedStart = true
                await start()
            } else {
                // The panel may have moved while the stream started.
                if let stream, let panel, let screen = panel.screen {
                    try? await stream.updateConfiguration(configuration(panel: panel, screen: screen))
                }
                if !needsSync { return }
            }
        }
    }

    private func start() async {
        guard CGPreflightScreenCaptureAccess() else {
            if !hasAskedForAccess {
                hasAskedForAccess = true
                CGRequestScreenCaptureAccess()
            }
            return
        }
        guard let panel, let screen = panel.screen, let id = screen.displayID,
              let content = try? await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true),
              let display = content.displays.first(where: { $0.displayID == id })
        else { return }
        let ownApp = content.applications.filter { $0.processID == ProcessInfo.processInfo.processIdentifier }
        let filter = SCContentFilter(display: display, excludingApplications: ownApp, exceptingWindows: [])
        let stream = SCStream(filter: filter, configuration: configuration(panel: panel, screen: screen), delegate: receiver)
        do {
            try stream.addStreamOutput(receiver, type: .screen, sampleHandlerQueue: .global(qos: .userInteractive))
            try await stream.startCapture()
        } catch {
            return
        }
        self.stream = stream
        displayID = id
    }

    private func panelMoved() {
        guard let stream, let panel, let screen = panel.screen, !isSyncing else {
            Task { await sync() }
            return
        }
        if screen.displayID == displayID {
            stream.updateConfiguration(configuration(panel: panel, screen: screen))
        } else {
            Task { await sync() }
        }
    }

    private func configuration(panel: NSPanel, screen: NSScreen) -> SCStreamConfiguration {
        let configuration = SCStreamConfiguration()
        // ScreenCaptureKit measures from the display's top left corner, AppKit from the bottom left.
        let panelRect = CGRect(
            x: panel.frame.minX - screen.frame.minX,
            y: screen.frame.maxY - panel.frame.maxY,
            width: panel.frame.width,
            height: panel.frame.height
        )
        let captured = panelRect.insetBy(dx: -Self.margin, dy: -Self.margin)
            .intersection(CGRect(origin: .zero, size: screen.frame.size))
        captureOrigin = CGPoint(x: captured.minX - panelRect.minX, y: captured.minY - panelRect.minY)
        receiver.scale = screen.backingScaleFactor
        configuration.sourceRect = captured
        configuration.width = Int(captured.width * screen.backingScaleFactor)
        configuration.height = Int(captured.height * screen.backingScaleFactor)
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.showsCursor = false
        return configuration
    }
}

private final class FrameReceiver: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    private let onFrame: @Sendable (ObjectIdentifier, CGImage, CGFloat) -> Void
    private let onStop: @Sendable (ObjectIdentifier) -> Void
    private let context = CIContext()
    var scale: CGFloat = 2

    init(onFrame: @escaping @Sendable (ObjectIdentifier, CGImage, CGFloat) -> Void, onStop: @escaping @Sendable (ObjectIdentifier) -> Void) {
        self.onFrame = onFrame
        self.onStop = onStop
    }

    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        onStop(ObjectIdentifier(stream))
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, let pixels = sampleBuffer.imageBuffer else { return }
        let picture = CIImage(cvPixelBuffer: pixels)
        guard let image = context.createCGImage(picture, from: picture.extent) else { return }
        onFrame(ObjectIdentifier(stream), image, scale)
    }
}
