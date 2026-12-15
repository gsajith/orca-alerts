public struct Bubble: Equatable, Identifiable, Sendable {
    /// The Agent's Orca pane key, which stays the same across `/clear` and Orca session changes.
    public let id: String
    public let worktreeName: String
    /// The Agent's Orca terminal handle, which changes when Orca restarts.
    public let terminalHandle: String
}

public struct BubbleModel: Sendable {
    /// Orca reports either state for an Agent that asked a question or hit a permission prompt, depending on the agent.
    private static let alwaysWaitingStates: Set<String> = ["waiting", "blocked"]
    private static let finishedState = "done"

    private struct FinishedTurn: Hashable, Sendable {
        let paneKey: String
        let stateStartedAt: Double

        init(_ agent: OrcaSnapshot.Agent) {
            paneKey = agent.paneKey
            stateStartedAt = agent.stateStartedAt
        }
    }

    private var seenTurns: Set<FinishedTurn> = []
    private var hasHadAvailableSnapshot = false

    public init() {}

    public mutating func update(with snapshot: OrcaSnapshot) -> [Bubble] {
        guard case .available(let worktrees, let activePaneKeys, let isOrcaFrontmost) = snapshot else { return [] }
        let isLaunchSnapshot = !hasHadAvailableSnapshot
        hasHadAvailableSnapshot = true
        for worktree in worktrees {
            for agent in worktree.agents where agent.state == Self.finishedState {
                let isViewed = Self.isViewed(
                    agent, in: worktree, activePaneKeys: activePaneKeys, isOrcaFrontmost: isOrcaFrontmost
                )
                if isLaunchSnapshot || isViewed {
                    seenTurns.insert(FinishedTurn(agent))
                }
            }
        }
        return worktrees.flatMap { worktree in
            worktree.agents
                .filter(isWaiting)
                .filter { agent in
                    !Self.isViewed(agent, in: worktree, activePaneKeys: activePaneKeys, isOrcaFrontmost: isOrcaFrontmost)
                }
                .map { Bubble(id: $0.paneKey, worktreeName: worktree.displayName, terminalHandle: $0.address) }
        }
    }

    private func isWaiting(_ agent: OrcaSnapshot.Agent) -> Bool {
        Self.alwaysWaitingStates.contains(agent.state)
            || (agent.state == Self.finishedState && !seenTurns.contains(FinishedTurn(agent)))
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
