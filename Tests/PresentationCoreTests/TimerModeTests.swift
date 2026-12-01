import XCTest
@testable import PresentationCore

final class TimerModeTests: XCTestCase {
    func testKnownModes() {
        XCTAssertEqual(TimerMode.clean("elapsed"), "elapsed")
        XCTAssertEqual(TimerMode.clean(" Up "), "elapsed")
        XCTAssertEqual(TimerMode.clean("COUNTUP"), "elapsed")
        XCTAssertEqual(TimerMode.clean("until"), "until")
    }

    func testEverythingElseCountsDown() {
        XCTAssertEqual(TimerMode.clean(nil), "countdown")
        XCTAssertEqual(TimerMode.clean("down"), "countdown")
        XCTAssertEqual(TimerMode.clean(""), "countdown")
    }
}
