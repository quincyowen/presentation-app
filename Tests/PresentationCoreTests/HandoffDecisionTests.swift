import XCTest
@testable import PresentationCore

final class HandoffDecisionTests: XCTestCase {
    private let plan = HandoffPlan(lostID: "main", lostName: "Main", targetID: "chapel", targetName: "Chapel", layers: [.slide, .lowerThird])

    func testPoliciesWhenReady() {
        XCTAssertEqual(HandoffDecision.decide(policy: .auto, plan: plan, ready: true), .handOff(plan))
        XCTAssertEqual(HandoffDecision.decide(policy: .ask, plan: plan, ready: true), .ask(HandoffMessage.text(lostName: "Main", targetName: "Chapel", layers: [.slide, .lowerThird])))
        XCTAssertEqual(HandoffDecision.decide(policy: .off, plan: plan, ready: true), .none)
    }

    func testNothingWithoutAPlanOrBeforeReady() {
        XCTAssertEqual(HandoffDecision.decide(policy: .auto, plan: nil, ready: true), .none)
        XCTAssertEqual(HandoffDecision.decide(policy: .auto, plan: plan, ready: false), .none)
        XCTAssertEqual(HandoffDecision.decide(policy: .ask, plan: nil, ready: false), .none)
    }
}
