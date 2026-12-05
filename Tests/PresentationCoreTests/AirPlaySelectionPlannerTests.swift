import XCTest
@testable import PresentationCore

final class AirPlaySelectionPlannerTests: XCTestCase {
    func testSavedReceiversThenFreeOnes() {
        let plan = AirPlaySelectionPlanner.plan(outputs: ["Stage", "Lobby", "Stream"], receivers: ["Lobby TV", "Chapel TV", "Stage TV"], saved: ["Lobby": "Lobby TV", "Stage": "Gone TV", "Stream": "Lobby TV"])
        XCTAssertEqual(plan, ["Lobby": "Lobby TV", "Stage": "Chapel TV", "Stream": "Stage TV"])
        XCTAssertEqual(AirPlaySelectionPlanner.plan(outputs: ["A", "B"], receivers: ["R1", "R2"], saved: ["B": "R1"]), ["B": "R1", "A": "R2"])
    }

    func testShortages() {
        XCTAssertEqual(AirPlaySelectionPlanner.plan(outputs: ["A", "B", "C"], receivers: ["R2", "R1"], saved: [:]), ["A": "R1", "B": "R2"])
        XCTAssertEqual(AirPlaySelectionPlanner.plan(outputs: ["A"], receivers: [], saved: ["A": "R1"]), [:])
        XCTAssertEqual(AirPlaySelectionPlanner.plan(outputs: [], receivers: ["R1"], saved: [:]), [:])
    }
}
