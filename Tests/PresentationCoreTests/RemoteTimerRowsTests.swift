import XCTest
@testable import PresentationCore

final class RemoteTimerRowsTests: XCTestCase {
    func testTimersBecomeRows() {
        let json: JSONValue = ["timers": [["name": " Sermon ", "text": "-0:05", "overrun": true], ["name": "Walk in", "text": "4:30"]]]
        XCTAssertEqual(RemoteTimerRows.rows(from: json), [
            RemoteTimerRow(name: "Sermon", text: "-0:05", isOverrun: true),
            RemoteTimerRow(name: "Walk in", text: "4:30", isOverrun: false),
        ])
    }

    func testBadEntriesAndMissingData() {
        let json: JSONValue = ["timers": [["text": "1:00"], ["name": "  "], ["name": "Doors"]]]
        XCTAssertEqual(RemoteTimerRows.rows(from: json), [RemoteTimerRow(name: "Doors", text: "--:--", isOverrun: false)])
        XCTAssertEqual(RemoteTimerRows.rows(from: nil), [])
        XCTAssertEqual(RemoteTimerRows.rows(from: [:]), [])
        XCTAssertEqual(RemoteTimerRows.rows(from: ["timers": "x"]), [])
    }
}
