import XCTest
@testable import PresentationCore

final class RemoteTimerRequestsTests: XCTestCase {
    func testQuickStart() {
        XCTAssertEqual(RemoteTimerRequests.quickStart(name: " Sermon ", minutes: 25), APIRequest(method: "POST", path: "/v1/timers", body: ["name": "Sermon", "mode": "countdown", "seconds": 1500]))
        XCTAssertEqual(RemoteTimerRequests.quickStart(name: "", minutes: 5), APIRequest(method: "POST", path: "/v1/timers", body: ["name": "Timer", "mode": "countdown", "seconds": 300]))
        XCTAssertNil(RemoteTimerRequests.quickStart(name: "Sermon", minutes: 0))
        XCTAssertNil(RemoteTimerRequests.quickStart(name: "Sermon", minutes: 181))
    }

    func testClear() {
        XCTAssertEqual(RemoteTimerRequests.clear(name: "Walk in"), APIRequest(method: "DELETE", path: "/v1/timers/Walk%20in"))
        XCTAssertEqual(RemoteTimerRequests.clear(name: "A/B"), APIRequest(method: "DELETE", path: "/v1/timers/A%2FB"))
        XCTAssertNil(RemoteTimerRequests.clear(name: "  "))
    }
}
