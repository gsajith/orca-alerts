public struct Bubble: Equatable, Identifiable, Sendable {
    /// The Agent's Orca pane key, which stays the same across `/clear` and Orca session changes.
    public let id: String
    public let worktreeName: String
    /// The Agent's Orca terminal handle, which changes when Orca restarts.
    public let terminalHandle: String
}

public struct BubbleModel: Sendable {
    /// Orca reports either state for a Waiting Agent, depending on the agent.
    private static let waitingStates: Set<String> = ["waiting", "blocked"]

    public init() {}

    public mutating func update(with snapshot: OrcaSnapshot) -> [Bubble] {
        guard case .available(let worktrees) = snapshot else { return [] }
        return worktrees.flatMap { worktree in
            worktree.agents
                .filter { Self.waitingStates.contains($0.state) }
                .map { Bubble(id: $0.paneKey, worktreeName: worktree.displayName, terminalHandle: $0.address) }
        }
    }
}
