import Foundation
import Testing
@testable import BubbleModel

private func fixture(_ name: String) throws -> OrcaSnapshot {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try OrcaSnapshot(psJSON: Data(contentsOf: url))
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
