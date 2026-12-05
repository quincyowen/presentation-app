import XCTest
@testable import PresentationCore

final class RemoteTimerScreenTests: XCTestCase {
    func testOverrunTimersComeFirst() {
        let json: JSONValue = ["timers": [["name": "Walk in", "text": "4:00"], ["name": "Sermon", "text": "-0:05", "overrun": true], ["name": "Offering", "text": "2:00"], ["name": "Prayer", "text": "-0:10", "overrun": true]]]
        let screen = RemoteTimerScreen.make(from: json)
        XCTAssertEqual(screen.rows.map { $0.name }, ["Sermon", "Prayer", "Walk in", "Offering"])
        XCTAssertEqual(screen.title, "Timers (4)")
        XCTAssertNil(screen.emptyText)
        guard let top = screen.rows.first else { return XCTFail("no rows") }
        XCTAssertEqual(RemoteTimerScreen.clearRequest(for: top), RemoteTimerRequests.clear(name: "Sermon"))
    }

    func testEmptyScreenAndQuickStarts() {
        let screen = RemoteTimerScreen.make(from: nil)
        XCTAssertEqual(screen, RemoteTimerScreen(rows: [], title: "Timers", emptyText: "No timers running"))
        let starts = RemoteTimerScreen.quickStartRequests(name: "Sermon")
        XCTAssertEqual(starts.count, 4)
        XCTAssertEqual(starts.first, RemoteTimerRequests.quickStart(name: "Sermon", minutes: 5))
        XCTAssertEqual(starts.last, RemoteTimerRequests.quickStart(name: "Sermon", minutes: 30))
    }
}
