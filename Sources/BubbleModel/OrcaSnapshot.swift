import Foundation

public enum OrcaSnapshot: Equatable, Sendable {
    case unavailable
    case available(worktrees: [Worktree])

    public struct Worktree: Decodable, Equatable, Sendable {
        public let displayName: String
        public let agents: [Agent]
    }

    public struct Agent: Decodable, Equatable, Sendable {
        public let paneKey: String
        public let state: String
        public let address: String
    }

    /// Decodes the output of `orca worktree ps --json`.
    public init(psJSON: Data) throws {
        struct Envelope: Decodable {
            struct Result: Decodable { let worktrees: [Worktree] }
            let result: Result
        }
        self = .available(worktrees: try JSONDecoder().decode(Envelope.self, from: psJSON).result.worktrees)
    }
}
