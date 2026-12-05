import XCTest
@testable import PresentationCore

final class CountdownTargetTests: XCTestCase {
    private var utc: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    func testSecondsUntil() {
        let now = Date(timeIntervalSince1970: 1_764_000_000) // 16:00:00 UTC
        XCTAssertEqual(CountdownTarget.seconds(untilHour: 16, minute: 30, now: now, calendar: utc), 1800)
        XCTAssertEqual(CountdownTarget.seconds(untilHour: 16, minute: 0, now: now, calendar: utc), 0)
        XCTAssertEqual(CountdownTarget.seconds(untilHour: 15, minute: 59, now: now, calendar: utc), 86_340)
        XCTAssertNil(CountdownTarget.seconds(untilHour: 24, minute: 0, now: now, calendar: utc))
        XCTAssertNil(CountdownTarget.seconds(untilHour: 9, minute: 60, now: now, calendar: utc))
        XCTAssertEqual(CountdownTarget.seconds(untilHour: 16, minute: 1, now: now.addingTimeInterval(10.7), calendar: utc), 49)
    }

    func testLabels() {
        XCTAssertEqual(CountdownTarget.label(hour: 9, minute: 30), "9:30 AM")
        XCTAssertEqual(CountdownTarget.label(hour: 0, minute: 0), "12:00 AM")
        XCTAssertEqual(CountdownTarget.label(hour: 12, minute: 5), "12:05 PM")
        XCTAssertEqual(CountdownTarget.label(hour: 18, minute: 0), "6:00 PM")
    }
}
