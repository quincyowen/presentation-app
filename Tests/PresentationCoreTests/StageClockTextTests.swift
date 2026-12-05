import XCTest
@testable import PresentationCore

final class StageClockTextTests: XCTestCase {
    func testTwelveHour() {
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: 0, use24Hour: false, showSeconds: false), "12:00 AM")
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: 45296, use24Hour: false, showSeconds: true), "12:34:56 PM")
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: 9 * 3600 + 300, use24Hour: false, showSeconds: false), "9:05 AM")
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: 13 * 3600, use24Hour: false, showSeconds: false), "1:00 PM")
    }

    func testTwentyFourHourAndWrap() {
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: 45296, use24Hour: true, showSeconds: true), "12:34:56")
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: 9 * 3600 + 300, use24Hour: true, showSeconds: false), "09:05")
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: 86_460, use24Hour: true, showSeconds: false), "00:01")
        XCTAssertEqual(StageClockText.text(secondsSinceMidnight: -60, use24Hour: true, showSeconds: false), "23:59")
    }
}
