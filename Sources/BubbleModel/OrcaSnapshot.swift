import Foundation

public enum OrcaSnapshot: Equatable, Sendable {
    case unavailable
    /// `activePaneKeys` maps a Worktree's `worktreeId` to the pane key of the active pane in its active tab.
    case available(worktrees: [Worktree], activePaneKeys: [String: String], isOrcaFrontmost: Bool)

    public struct Worktree: Decodable, Equatable, Sendable {
        public let worktreeId: String
        public let displayName: String
        public let repo: String?
        public let isMainWorktree: Bool?
        public let isActive: Bool
        /// Covers the whole Worktree, not one Agent.
        public let unread: Bool?
        public let agents: [Agent]

        /// A repo's main Worktree is usually called "main", which says nothing about which repo it is.
        public var name: String { isMainWorktree == true ? repo ?? displayName : displayName }
    }

    public struct Agent: Decodable, Equatable, Sendable {
        public let paneKey: String
        public let state: String
        /// Epoch milliseconds.
        public let stateStartedAt: Int
        /// Orca leaves this out for an Agent whose session has closed.
        public let address: String?
        public let lastAssistantMessage: String?
        public let conversationName: String?
        public let toolName: String?
        /// Orca's one-line preview of the tool's main input, such as the command for Bash.
        public let toolInput: String?

        /// Terminal Agents have a `term_` handle. A chat Agent's address is its Orca session id instead.
        public var terminalHandle: String? { address.flatMap { $0.hasPrefix("term_") ? $0 : nil } }

        private enum CodingKeys: String, CodingKey {
            case paneKey, state, stateStartedAt, address, lastAssistantMessage, conversationName, toolName, toolInput, mainAgent
        }

        private struct MainAgent: Decodable {
            let state: String
            let stateStartedAt: Int
        }

        /// Orca reports the top-level state as `working` while a shell the Agent started keeps running,
        /// even after the Agent's turn has ended, so the main agent's state wins when Orca sends one.
        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let mainAgent = try container.decodeIfPresent(MainAgent.self, forKey: .mainAgent)
            paneKey = try container.decode(String.self, forKey: .paneKey)
            state = try mainAgent?.state ?? container.decode(String.self, forKey: .state)
            stateStartedAt = try mainAgent?.stateStartedAt ?? container.decode(Int.self, forKey: .stateStartedAt)
            address = try container.decodeIfPresent(String.self, forKey: .address)
            lastAssistantMessage = try container.decodeIfPresent(String.self, forKey: .lastAssistantMessage)
            conversationName = try container.decodeIfPresent(String.self, forKey: .conversationName)
            toolName = try container.decodeIfPresent(String.self, forKey: .toolName)
            toolInput = try container.decodeIfPresent(String.self, forKey: .toolInput)
        }
    }

    /// Decodes the output of `orca worktree ps --json` and `orca terminal list --include-visual-layouts --json`.
    public init(psJSON: Data, terminalListJSON: Data, isOrcaFrontmost: Bool) throws {
        let decoder = JSONDecoder()
        let worktrees = try decoder.decode(PSEnvelope.self, from: psJSON).result.worktrees
        let layouts = try decoder.decode(TerminalListEnvelope.self, from: terminalListJSON).result.visualLayouts ?? []
        self = .available(
            worktrees: worktrees,
            activePaneKeys: Dictionary(
                layouts.compactMap { layout in layout.root.activePaneKey.map { (layout.worktreeId, $0) } },
                uniquingKeysWith: { first, _ in first }
            ),
            isOrcaFrontmost: isOrcaFrontmost
        )
    }
}

private struct PSEnvelope: Decodable {
    struct Result: Decodable { let worktrees: [OrcaSnapshot.Worktree] }
    let result: Result
}

private struct TerminalListEnvelope: Decodable {
    struct Result: Decodable {
        /// Orca leaves this key out when there are no terminals.
        let visualLayouts: [VisualLayout]?
    }
    let result: Result
}

private struct VisualLayout: Decodable {
    /// A single tab group carries `activeTabId` and `tabs`. When the Worktree is split into several tab groups,
    /// the root is a split with neither, and no pane counts as active.
    struct Root: Decodable {
        struct Tab: Decodable {
            let tabId: String
            let activeLeafId: String
        }
        let activeTabId: String?
        let tabs: [Tab]?

        var activePaneKey: String? {
            guard let activeTab = tabs?.first(where: { $0.tabId == activeTabId }) else { return nil }
            return "\(activeTab.tabId):\(activeTab.activeLeafId)"
        }
    }
    let worktreeId: String
    let root: Root
}
