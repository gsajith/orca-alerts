/// What clicking a Bubble opens in Orca. Orca can switch to a terminal Agent's pane, but only to a chat Agent's Worktree.
public enum ClickTarget: Equatable, Sendable {
    /// An Orca terminal handle, which changes when Orca restarts.
    case terminal(String)
    case worktree(String)
}

public struct Bubble: Equatable, Identifiable, Sendable {
    /// The Agent's Orca pane key, which stays the same across `/clear` and Orca session changes.
    public let id: String
    public let worktreeName: String
    public let clickTarget: ClickTarget
    /// The full text; the view cuts it to fit.
    public let snippet: String?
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
    /// Orca reports either state for an Agent that asked a question or hit a permission prompt, depending on the agent.
    private static let alwaysWaitingStates: Set<String> = ["waiting", "blocked"]
    private static let finishedState = "done"
    private static let maxBubbles = 5

    private struct FinishedTurn: Hashable, Sendable {
        let paneKey: String
        let stateStartedAt: Int

        init(_ agent: OrcaSnapshot.Agent) {
            paneKey = agent.paneKey
            stateStartedAt = agent.stateStartedAt
        }
    }

    private var seenTurns: Set<FinishedTurn> = []
    private var hasHadAvailableSnapshot = false

    public init() {}

    public mutating func update(with snapshot: OrcaSnapshot) -> BubbleStack {
        guard case .available(let worktrees, let activePaneKeys, let isOrcaFrontmost) = snapshot else { return .empty }
        let isLaunchSnapshot = !hasHadAvailableSnapshot
        hasHadAvailableSnapshot = true
        for worktree in worktrees {
            for agent in worktree.agents where agent.state == Self.finishedState {
                let isViewed = Self.isViewed(
                    agent, in: worktree, activePaneKeys: activePaneKeys, isOrcaFrontmost: isOrcaFrontmost
                )
                // A closed Agent has no address, and its last turn is old news even in an unread Worktree.
                let wasUnreadAtLaunch = worktree.unread == true && agent.address != nil
                if isViewed || (isLaunchSnapshot && !wasUnreadAtLaunch) {
                    seenTurns.insert(FinishedTurn(agent))
                }
            }
        }
        let waiting = worktrees
            .flatMap { worktree in
                worktree.agents
                    .filter(isWaiting)
                    .filter { agent in
                        !Self.isViewed(agent, in: worktree, activePaneKeys: activePaneKeys, isOrcaFrontmost: isOrcaFrontmost)
                    }
                    .map { (worktree: worktree, agent: $0) }
            }
            .sorted { $0.agent.stateStartedAt < $1.agent.stateStartedAt }
            .map { worktree, agent in
                Bubble(
                    id: agent.paneKey,
                    worktreeName: worktree.name,
                    clickTarget: agent.terminalHandle.map(ClickTarget.terminal) ?? .worktree(worktree.worktreeId),
                    snippet: Self.snippet(for: agent)
                )
            }
        return BubbleStack(
            bubbles: Array(waiting.prefix(Self.maxBubbles)),
            overflowCount: max(0, waiting.count - Self.maxBubbles)
        )
    }

    private func isWaiting(_ agent: OrcaSnapshot.Agent) -> Bool {
        Self.alwaysWaitingStates.contains(agent.state)
            || (agent.state == Self.finishedState && !seenTurns.contains(FinishedTurn(agent)))
    }

    /// Orca has no last message for an Agent resumed after a restart, so its conversation name stands in.
    /// Orca keeps an Agent's last `toolName` after the tool has run, so only a Waiting state means the tool is at a permission prompt.
    private static func snippet(for agent: OrcaSnapshot.Agent) -> String? {
        guard alwaysWaitingStates.contains(agent.state), let toolName = agent.toolName else {
            return agent.lastAssistantMessage ?? agent.conversationName
        }
        guard let toolInput = agent.toolInput else { return "Wants to run \(toolName)" }
        return "Wants to run \(toolName): \(toolInput)"
    }

    private static func isViewed(
        _ agent: OrcaSnapshot.Agent,
        in worktree: OrcaSnapshot.Worktree,
        activePaneKeys: [String: String],
        isOrcaFrontmost: Bool
    ) -> Bool {
        guard isOrcaFrontmost, worktree.isActive else { return false }
        // Orca's terminal layouts leave out chat tabs, so a chat Agent counts as viewed while its Worktree is shown.
        guard agent.terminalHandle != nil else { return true }
        return activePaneKeys[worktree.worktreeId] == agent.paneKey
    }
}
