import Foundation
import Testing
@testable import BubbleModel

private func fixtureData(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
}

private func fixture(
    _ psName: String,
    terminalList terminalListName: String = "terminal-list-no-layouts",
    isOrcaFrontmost: Bool = false
) throws -> OrcaSnapshot {
    try OrcaSnapshot(
        psJSON: fixtureData(psName),
        terminalListJSON: fixtureData(terminalListName),
        isOrcaFrontmost: isOrcaFrontmost
    )
}

@Test func agentThatAskedAQuestionGetsABubbleWithItsWorktreeName() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-mixed-states"))

    #expect(bubbles.contains(Bubble(id: "tab-a:leaf-question", worktreeName: "login-form", clickTarget: .terminal("term_question-1"), snippet: nil)))
}

@Test func agentAtAPermissionPromptGetsABubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-mixed-states"))

    #expect(bubbles.contains(Bubble(id: "tab-b:leaf-permission", worktreeName: "login-form", clickTarget: .terminal("term_permission-1"), snippet: nil)))
}

@Test func workingAgentGetsNoBubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-mixed-states"))

    #expect(!bubbles.contains { $0.id == "tab-c:leaf-working" })
}

@Test func orcaUnavailableShowsNoBubbles() {
    var model = BubbleModel()

    #expect(model.update(with: .unavailable).isEmpty)
}

@Test func twoWaitingAgentsInOneWorktreeEachGetABubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-mixed-states"))

    #expect(bubbles.filter { $0.worktreeName == "login-form" }.count == 2)
}

@Test func bubbleCarriesTheAgentsTerminalHandleFromTheLatestSnapshot() throws {
    var model = BubbleModel()
    _ = model.update(with: try fixture("ps-mixed-states"))
    let bubbles = model.update(with: try fixture("ps-after-orca-restart"))

    #expect(bubbles.first { $0.id == "tab-a:leaf-question" }?.clickTarget == .terminal("term_question-2"))
}

@Test func viewedAgentGetsNoBubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-viewed", isOrcaFrontmost: true)
    )

    #expect(!bubbles.contains { $0.id == "tab-a:leaf-question" })
}

@Test func agentOnTheActivePaneGetsABubbleWhileOrcaIsNotFrontmost() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-viewed", isOrcaFrontmost: false)
    )

    #expect(bubbles.contains { $0.id == "tab-a:leaf-question" && $0.worktreeName == "login-form" })
}

@Test func agentOnTheActivePaneOfAnInactiveWorktreeGetsABubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-viewed", isOrcaFrontmost: true)
    )

    #expect(bubbles.contains { $0.id == "tab-c:leaf-question" && $0.worktreeName == "search-api" })
}

@Test func otherWaitingAgentsInTheViewedWorktreeKeepTheirBubbles() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-viewed", isOrcaFrontmost: true)
    )

    #expect(bubbles.contains { $0.id == "tab-a:leaf-split" && $0.worktreeName == "login-form" })
    #expect(bubbles.contains { $0.id == "tab-b:leaf-permission" && $0.worktreeName == "login-form" })
}

@Test func worktreeSplitIntoTabGroupsKeepsItsBubbles() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-split-groups", isOrcaFrontmost: true)
    )

    #expect(bubbles.contains { $0.id == "tab-a:leaf-question" && $0.worktreeName == "login-form" })
}

@Test func agentThatHasWaitedLongestIsNearestTheCorner() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-seven-waiting"))

    #expect(bubbles.map(\.id).prefix(3) == ["tab-a:leaf-2", "tab-c:leaf-1", "tab-b:leaf-1"])
}

@Test func newWaitingAgentJoinsAtTheTopWithoutMovingTheOthers() throws {
    var model = BubbleModel()
    let before = model.update(with: try fixture("ps-before-new-waiting-agent"))
    let after = model.update(with: try fixture("ps-after-new-waiting-agent"))

    #expect(before.map(\.id) == ["tab-a:leaf-2", "tab-c:leaf-1", "tab-b:leaf-1"])
    #expect(after.map(\.id) == ["tab-a:leaf-2", "tab-c:leaf-1", "tab-b:leaf-1", "tab-a:leaf-1"])
}

@Test func sevenWaitingAgentsShowFiveBubblesAndAPlusTwoBubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-seven-waiting"))

    #expect(bubbles.map(\.id) == ["tab-a:leaf-2", "tab-c:leaf-1", "tab-b:leaf-1", "tab-c:leaf-2", "tab-a:leaf-1"])
    #expect(bubbles.overflowCount == 2)
}

@Test func agentThatFinishesItsTurnGetsABubble() throws {
    var model = BubbleModel()
    _ = model.update(with: try fixture("ps-turn-working"))
    let bubbles = model.update(with: try fixture("ps-turn-ended"))

    #expect(bubbles.contains { $0.id == "tab-a:leaf-finished" && $0.worktreeName == "login-form" && $0.clickTarget == .terminal("term_leaf-finished") })
}

@Test func agentThatHadFinishedAtLaunchGetsNoBubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-turn-ended"))

    #expect(!bubbles.contains { $0.id == "tab-a:leaf-finished" })
}

@Test func agentsWaitingOnAQuestionOrPermissionPromptAtLaunchGetBubbles() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-turn-ended"))

    #expect(bubbles.contains { $0.id == "tab-b:leaf-permission" })
    #expect(bubbles.contains { $0.id == "tab-c:leaf-question" })
}

@Test func agentThatHadFinishedWhenOrcaAppearedAfterLaunchGetsNoBubble() throws {
    var model = BubbleModel()
    _ = model.update(with: .unavailable)
    let bubbles = model.update(with: try fixture("ps-turn-ended"))

    #expect(!bubbles.contains { $0.id == "tab-a:leaf-finished" })
}

@Test func agentThatFinishesAfterOrcaBrieflyBecameUnavailableGetsABubble() throws {
    var model = BubbleModel()
    _ = model.update(with: try fixture("ps-turn-working"))
    _ = model.update(with: .unavailable)
    let bubbles = model.update(with: try fixture("ps-turn-ended"))

    #expect(bubbles.contains { $0.id == "tab-a:leaf-finished" })
}

@Test func finishedAgentViewedAndThenLeftGetsNoBubble() throws {
    var model = BubbleModel()
    _ = model.update(with: try fixture("ps-turn-working"))
    _ = model.update(with: try fixture("ps-turn-ended"))
    _ = model.update(with: try fixture("ps-turn-ended", terminalList: "terminal-list-finished-viewed", isOrcaFrontmost: true))
    let bubbles = model.update(with: try fixture("ps-turn-ended", terminalList: "terminal-list-finished-viewed", isOrcaFrontmost: false))

    #expect(!bubbles.contains { $0.id == "tab-a:leaf-finished" })
}

@Test func seenAgentGetsABubbleAgainWhenItsNextTurnEnds() throws {
    var model = BubbleModel()
    _ = model.update(with: try fixture("ps-turn-working"))
    _ = model.update(with: try fixture("ps-turn-ended", terminalList: "terminal-list-finished-viewed", isOrcaFrontmost: true))
    _ = model.update(with: try fixture("ps-turn-ended", terminalList: "terminal-list-finished-viewed", isOrcaFrontmost: false))
    let bubbles = model.update(with: try fixture("ps-next-turn-ended"))

    #expect(bubbles.contains { $0.id == "tab-a:leaf-finished" && $0.worktreeName == "login-form" && $0.clickTarget == .terminal("term_leaf-finished") })
}

@Test func agentAtAPermissionPromptViewedAndThenLeftKeepsItsBubble() throws {
    var model = BubbleModel()
    _ = model.update(with: try fixture("ps-turn-ended", terminalList: "terminal-list-permission-viewed", isOrcaFrontmost: true))
    let bubbles = model.update(with: try fixture("ps-turn-ended", terminalList: "terminal-list-permission-viewed", isOrcaFrontmost: false))

    #expect(bubbles.contains { $0.id == "tab-b:leaf-permission" && $0.worktreeName == "login-form" && $0.clickTarget == .terminal("term_leaf-permission") })
}

@Test func agentAtAPermissionPromptShowsTheToolAndItsInputAsTheSnippet() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-snippets"))

    #expect(bubbles.first { $0.id == "tab-a:leaf-permission" }?.snippet == "Wants to run Bash: npm test -- --watch=false")
}

@Test func agentWithoutAToolShowsItsWholeLastMessageAsTheSnippet() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-snippets"))

    #expect(
        bubbles.first { $0.id == "tab-b:leaf-question" }?.snippet
            == "The form now validates the card number.\n\nShould it also check the expiry date before submitting, or leave that to the payment provider?"
    )
}

@Test func agentAtAPermissionPromptForAToolWithoutInputShowsTheToolAlone() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-snippets"))

    #expect(bubbles.first { $0.id == "tab-c:leaf-permission-no-input" }?.snippet == "Wants to run mcp__tracker__get_ticket")
}

@Test func agentWhoseTurnEndedWithAShellStillRunningGetsABubble() throws {
    var model = BubbleModel()
    _ = model.update(with: try fixture("ps-turn-working"))
    let bubbles = model.update(with: try fixture("ps-turn-ended-shell-running"))

    #expect(bubbles.contains { $0.id == "tab-a:leaf-finished" })
}

@Test func chatAgentInTheShownWorktreeGetsNoBubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-chat-agent", isOrcaFrontmost: true))

    #expect(!bubbles.contains { $0.id == "structured-agent-session-chat-1:leaf-1" })
}

@Test func chatAgentBubbleOpensItsWorktreeWhileOrcaIsNotFrontmost() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-chat-agent", isOrcaFrontmost: false))

    #expect(
        bubbles.first { $0.id == "structured-agent-session-chat-1:leaf-1" }?.clickTarget
            == .worktree("repo-1::/work/notes-app")
    )
}

@Test func closedAgentWithoutAnAddressDoesNotHideOtherBubbles() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-agent-without-address"))

    #expect(bubbles.map(\.id) == ["tab-a:leaf-question"])
}

@Test func onlyOpenAgentsInUnreadWorktreesGetBubblesForTurnsFinishedBeforeLaunch() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-unread-at-launch"))

    #expect(bubbles.map(\.id) == ["tab-a:leaf-unread"])
}

@Test func mainWorktreeBubbleIsNamedAfterItsRepo() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-labels"))

    #expect(bubbles.map(\.worktreeName) == ["notes-app", "login-form"])
}

@Test func snippetFallsBackToTheConversationNameWithoutALastMessage() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-labels"))

    #expect(bubbles.map(\.snippet) == ["Set up the linter", "The form is ready."])
}
