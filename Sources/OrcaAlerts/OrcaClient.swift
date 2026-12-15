import AppKit
import BubbleModel

enum OrcaClient {
    private static let bundleID = "com.stablyai.orca"
    private static let cliURL = URL(fileURLWithPath: "/Applications/Orca.app/Contents/Resources/bin/orca")

    private struct CLIFailure: Error {}

    private static let cliTimeout: TimeInterval = 3

    /// The CLI may start Orca when it isn't running, and polling must never start Orca.
    @MainActor
    static func fetchSnapshot() async -> OrcaSnapshot {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty else {
            return .unavailable
        }
        do {
            async let psJSON = runCLI(["worktree", "ps", "--json"])
            async let terminalListJSON = runCLI(["terminal", "list", "--include-visual-layouts", "--json"])
            return try await OrcaSnapshot(
                psJSON: psJSON,
                terminalListJSON: terminalListJSON,
                isOrcaFrontmost: NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundleID
            )
        } catch {
            return .unavailable
        }
    }

    /// Neither `orca terminal switch` nor `orca worktree activate` raises Orca's window.
    @MainActor
    static func open(_ target: ClickTarget) async {
        switch target {
        case .terminal(let handle):
            _ = try? await runCLI(["terminal", "switch", "--terminal", handle])
        case .worktree(let worktreeId):
            _ = try? await runCLI(["worktree", "activate", "--worktree", "id:\(worktreeId)"])
        }
        guard let orcaURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return }
        _ = try? await NSWorkspace.shared.openApplication(at: orcaURL, configuration: NSWorkspace.OpenConfiguration())
    }

    private static func runCLI(_ arguments: [String]) async throws -> Data {
        try await Task.detached {
            let process = Process()
            process.executableURL = cliURL
            process.arguments = arguments
            let stdout = Pipe()
            process.standardOutput = stdout
            process.standardError = FileHandle.nullDevice
            try process.run()
            DispatchQueue.global().asyncAfter(deadline: .now() + cliTimeout) {
                if process.isRunning { process.terminate() }
            }
            let data = stdout.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { throw CLIFailure() }
            return data
        }.value
    }
}
