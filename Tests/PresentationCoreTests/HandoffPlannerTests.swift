import XCTest
@testable import PresentationCore

final class HandoffPlannerTests: XCTestCase {
    private let main = OutputSnapshot(id: "main", name: "Main", kind: .physicalDisplay, layers: [.slide, .lowerThird])
    private let lobby = OutputSnapshot(id: "lobby", name: "Lobby", kind: .ndiFull, width: 3840, height: 2160, layers: [.background])
    private let stage = OutputSnapshot(id: "stage", name: "Stage", kind: .physicalDisplay, width: 1280, height: 720)
    private let chapel = OutputSnapshot(id: "chapel", name: "Chapel", kind: .physicalDisplay)

    func testChainThenBestTarget() {
        let outputs = [main, lobby, stage, chapel]
        XCTAssertEqual(HandoffPlanner.plan(lostID: "main", outputs: outputs, chain: []), HandoffPlan(lostID: "main", lostName: "Main", targetID: "chapel", targetName: "Chapel", layers: [.slide, .lowerThird]))
        XCTAssertEqual(HandoffPlanner.plan(lostID: "main", outputs: outputs, chain: ["stage", "lobby"])?.targetID, "stage")
        XCTAssertEqual(HandoffPlanner.plan(lostID: "main", outputs: outputs, chain: ["gone", "lobby"]), HandoffPlan(lostID: "main", lostName: "Main", targetID: "lobby", targetName: "Lobby", layers: [.background, .slide, .lowerThird]))
    }

    func testNoPlanWithoutAUsableTarget() {
        XCTAssertNil(HandoffPlanner.plan(lostID: "nope", outputs: [main, chapel], chain: []))
        var off = chapel
        off.enabled = false
        var gone = lobby
        gone.available = false
        XCTAssertNil(HandoffPlanner.plan(lostID: "main", outputs: [main, off, gone], chain: ["chapel", "lobby"]))
        XCTAssertEqual(HandoffPlanner.plan(lostID: "main", outputs: [main, off, stage], chain: ["chapel"])?.targetID, "stage")
    }
}
