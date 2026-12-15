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

    #expect(bubbles.contains(Bubble(id: "tab-a:leaf-question", worktreeName: "login-form")))
}

@Test func agentAtAPermissionPromptGetsABubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(with: try fixture("ps-mixed-states"))

    #expect(bubbles.contains(Bubble(id: "tab-b:leaf-permission", worktreeName: "login-form")))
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

    #expect(bubbles.contains(Bubble(id: "tab-a:leaf-question", worktreeName: "login-form")))
}

@Test func agentOnTheActivePaneOfAnInactiveWorktreeGetsABubble() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-viewed", isOrcaFrontmost: true)
    )

    #expect(bubbles.contains(Bubble(id: "tab-c:leaf-question", worktreeName: "search-api")))
}

@Test func otherWaitingAgentsInTheViewedWorktreeKeepTheirBubbles() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-viewed", isOrcaFrontmost: true)
    )

    #expect(bubbles.contains(Bubble(id: "tab-a:leaf-split", worktreeName: "login-form")))
    #expect(bubbles.contains(Bubble(id: "tab-b:leaf-permission", worktreeName: "login-form")))
}

@Test func worktreeSplitIntoTabGroupsKeepsItsBubbles() throws {
    var model = BubbleModel()
    let bubbles = model.update(
        with: try fixture("ps-viewed", terminalList: "terminal-list-split-groups", isOrcaFrontmost: true)
    )

    #expect(bubbles.contains(Bubble(id: "tab-a:leaf-question", worktreeName: "login-form")))
}
