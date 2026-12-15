public struct Bubble: Equatable, Identifiable, Sendable {
    /// The Agent's Orca pane key, which stays the same across `/clear` and Orca session changes.
    public let id: String
    public let worktreeName: String
    /// The Agent's Orca terminal handle, which changes when Orca restarts.
    public let terminalHandle: String
}

/// The Bubbles to show, the longest-Waiting Agent first, and how many more Waiting Agents the "+N" Bubble stands for.
public struct BubbleStack: Equatable, Sendable, RandomAccessCollection {
    public let bubbles: [Bubble]
    public let overflowCount: Int

    public static let empty = BubbleStack(bubbles: [], overflowCount: 0)

    public var startIndex: Int { bubbles.startIndex }
    public var endIndex: Int { bubbles.endIndex }
    public subscript(position: Int) -> Bubble { bubbles[position] }
}

public struct BubbleModel: Sendable {
    /// Orca reports either state for a Waiting Agent, depending on the agent.
    private static let waitingStates: Set<String> = ["waiting", "blocked"]
    private static let maxBubbles = 5

    public init() {}

    public mutating func update(with snapshot: OrcaSnapshot) -> BubbleStack {
        guard case .available(let worktrees, let activePaneKeys, let isOrcaFrontmost) = snapshot else { return .empty }
        let waiting = worktrees
            .flatMap { worktree in
                worktree.agents
                    .filter { Self.waitingStates.contains($0.state) }
                    .filter { agent in
                        !Self.isViewed(agent, in: worktree, activePaneKeys: activePaneKeys, isOrcaFrontmost: isOrcaFrontmost)
                    }
                    .map { (worktree: worktree, agent: $0) }
            }
            .sorted { $0.agent.stateStartedAt < $1.agent.stateStartedAt }
            .map { worktree, agent in
                Bubble(id: agent.paneKey, worktreeName: worktree.displayName, terminalHandle: agent.address)
            }
        return BubbleStack(
            bubbles: Array(waiting.prefix(Self.maxBubbles)),
            overflowCount: max(0, waiting.count - Self.maxBubbles)
        )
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
