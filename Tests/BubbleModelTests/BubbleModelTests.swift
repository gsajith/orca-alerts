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

    #expect(bubbles.contains(Bubble(id: "tab-a:leaf-question", worktreeName: "login-form", terminalHandle: "term_question-1", snippet: nil)))
}

@Test func agentAtAPermissionPromptGetsABubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-mixed-states"))

    #expect(bubbles.contains(Bubble(id: "tab-b:leaf-permission", worktreeName: "login-form", terminalHandle: "term_permission-1", snippet: nil)))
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

    #expect(bubbles.first { $0.id == "tab-a:leaf-question" }?.terminalHandle == "term_question-2")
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
