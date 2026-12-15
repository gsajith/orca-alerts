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
        guard case .available(let worktrees, let activePaneKeys, let isOrcaFrontmost) = snapshot else { return [] }
        return worktrees.flatMap { worktree in
            worktree.agents
                .filter { Self.waitingStates.contains($0.state) }
                .filter { agent in
                    !Self.isViewed(agent, in: worktree, activePaneKeys: activePaneKeys, isOrcaFrontmost: isOrcaFrontmost)
                }
                .map { Bubble(id: $0.paneKey, worktreeName: worktree.displayName, terminalHandle: $0.address) }
        }
    }

    private static func isViewed(
        _ agent: OrcaSnapshot.Agent,
        in worktree: OrcaSnapshot.Worktree,
        activePaneKeys: [String: String],
        isOrcaFrontmost: Bool
    ) -> Bool {
        isOrcaFrontmost && worktree.isActive && activePaneKeys[worktree.worktreeId] == agent.paneKey
    }
}
