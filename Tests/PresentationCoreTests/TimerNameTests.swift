import XCTest
@testable import PresentationCore

final class TimerNameTests: XCTestCase {
    func testMissingIsTimer() {
        XCTAssertEqual(TimerName.clean(nil), "Timer")
        XCTAssertEqual(TimerName.clean("   "), "Timer")
    }

    func testTrimsAndCuts() {
        XCTAssertEqual(TimerName.clean(" Sermon "), "Sermon")
        XCTAssertEqual(TimerName.clean(String(repeating: "a", count: 50)), String(repeating: "a", count: 40))
    }
}
