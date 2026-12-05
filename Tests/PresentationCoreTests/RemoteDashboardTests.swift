import XCTest
@testable import PresentationCore

final class RemoteDashboardTests: XCTestCase {
    func testDashboardFromTheThreeAnswers() {
        let live: JSONValue = ["live": ["title": "Amazing Grace", "section": "Verse 1"], "liveIndex": 2, "slideCount": 9]
        let timers: JSONValue = ["timers": [["name": "Sermon", "text": "-0:05", "overrun": true], ["name": "Walk in", "text": "4:00"]]]
        let cues: JSONValue = ["cues": [["id": "a", "name": "A"], ["id": "b", "name": "B"], ["id": "c", "name": "C"], ["id": "d", "name": "D"], ["id": "e", "name": "E"]]]
        let dashboard = RemoteDashboard.make(live: live, timers: timers, cues: cues, columns: 2)
        XCTAssertEqual(dashboard.statusLine, "Amazing Grace \u{00B7} Verse 1 \u{00B7} 3 of 9")
        XCTAssertEqual(dashboard.live.position, "3 of 9")
        XCTAssertEqual(dashboard.timers.map { $0.name }, ["Sermon", "Walk in"])
        XCTAssertTrue(dashboard.hasOverrun)
        XCTAssertEqual(dashboard.macroGrid.map { $0.count }, [2, 2, 1])
        XCTAssertEqual(dashboard.macroGrid[2][0].id, "e")
        XCTAssertEqual(dashboard.macroGrid[1].map { $0.title }, ["C", "D"])
        let calm = RemoteDashboard.make(live: ["live": ["title": "Welcome"]], timers: ["timers": [["name": "Walk in", "text": "4:00"]]], cues: nil, columns: 3)
        XCTAssertEqual(calm.statusLine, "Welcome")
        XCTAssertFalse(calm.hasOverrun)
        XCTAssertTrue(calm.macroGrid.isEmpty)
    }

    func testEmptyAnswersAndRefreshCalls() {
        let empty = RemoteDashboard.make(live: nil, timers: nil, cues: nil, columns: 3)
        XCTAssertEqual(empty.statusLine, "Nothing live")
        XCTAssertTrue(empty.timers.isEmpty)
        XCTAssertTrue(empty.macroGrid.isEmpty)
        XCTAssertFalse(empty.hasOverrun)
        XCTAssertEqual(empty.live, RemoteLiveSummary.make(from: nil))
        XCTAssertEqual(RemoteDashboard.refreshRequests(), [
            APIRequest(method: "GET", path: "/v1/live"),
            APIRequest(method: "GET", path: "/v1/timers"),
            APIRequest(method: "GET", path: "/v1/cues"),
        ])
    }
}
