import AppKit
import ScreenCaptureKit

/// The screen behind the Overlay, captured live so the Bubbles' glass can bend it.
/// Capturing needs Screen Recording permission. Without it, `frame` stays nil.
@MainActor @Observable
final class Backdrop {
    struct Frame {
        let image: CGImage
        let scale: CGFloat
    }

    private(set) var frame: Frame?
    private(set) var screenSize: CGSize = .zero

    @ObservationIgnored private weak var panel: NSPanel?
    @ObservationIgnored private var stream: SCStream?
    @ObservationIgnored private var displayID: CGDirectDisplayID?
    @ObservationIgnored private var isWanted = false
    @ObservationIgnored private var isSyncing = false
    @ObservationIgnored private var hasAskedForAccess = false
    @ObservationIgnored private lazy var receiver = FrameReceiver { [weak self] image, scale in
        Task { @MainActor in self?.frame = Frame(image: image, scale: scale) }
    }

    func follow(_ panel: NSPanel) {
        self.panel = panel
        NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.panelMoved() }
        }
    }

    /// Captures only while there are Bubbles to draw, so macOS shows its screen recording indicator only then.
    func setCapturing(_ wanted: Bool) {
        isWanted = wanted
        Task { await sync() }
    }

    private func sync() async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        if isWanted, stream == nil {
            await start()
        } else if !isWanted, let stream {
            self.stream = nil
            frame = nil
            try? await stream.stopCapture()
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
        let stream = SCStream(filter: filter, configuration: configuration(panel: panel, screen: screen), delegate: nil)
        receiver.scale = screen.backingScaleFactor
        do {
            try stream.addStreamOutput(receiver, type: .screen, sampleHandlerQueue: .global(qos: .userInteractive))
            try await stream.startCapture()
        } catch {
            return
        }
        self.stream = stream
        displayID = id
        screenSize = screen.frame.size
    }

    private func panelMoved() {
        guard let stream, let panel, let screen = panel.screen else { return }
        if screen.displayID == displayID {
            stream.updateConfiguration(configuration(panel: panel, screen: screen))
        } else {
            Task {
                self.stream = nil
                try? await stream.stopCapture()
                await sync()
            }
        }
    }

    private func configuration(panel: NSPanel, screen: NSScreen) -> SCStreamConfiguration {
        let configuration = SCStreamConfiguration()
        let frame = panel.frame
        // ScreenCaptureKit measures from the display's top left corner, AppKit from the bottom left.
        configuration.sourceRect = CGRect(
            x: frame.minX - screen.frame.minX,
            y: screen.frame.maxY - frame.maxY,
            width: frame.width,
            height: frame.height
        )
        configuration.width = Int(frame.width * screen.backingScaleFactor)
        configuration.height = Int(frame.height * screen.backingScaleFactor)
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        configuration.pixelFormat = kCVPixelFormatType_32BGRA
        configuration.showsCursor = false
        return configuration
    }
}

private final class FrameReceiver: NSObject, SCStreamOutput, @unchecked Sendable {
    private let onFrame: @Sendable (CGImage, CGFloat) -> Void
    private let context = CIContext()
    var scale: CGFloat = 2

    init(onFrame: @escaping @Sendable (CGImage, CGFloat) -> Void) {
        self.onFrame = onFrame
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, let pixels = sampleBuffer.imageBuffer else { return }
        let picture = CIImage(cvPixelBuffer: pixels)
        guard let image = context.createCGImage(picture, from: picture.extent) else { return }
        onFrame(image, scale)
    }
}
