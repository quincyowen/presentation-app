import XCTest
@testable import PresentationCore

final class TimerSecondsTests: XCTestCase {
    func testNumbersAndText() {
        XCTAssertEqual(TimerSeconds.clean(90.5), 90.5)
        XCTAssertEqual(TimerSeconds.clean(600), 600)
        XCTAssertEqual(TimerSeconds.clean(" 300 "), 300)
        XCTAssertEqual(TimerSeconds.clean(100000), 86400)
    }

    func testBadValuesAreZero() {
        XCTAssertEqual(TimerSeconds.clean("x"), 0)
        XCTAssertEqual(TimerSeconds.clean(nil), 0)
        XCTAssertEqual(TimerSeconds.clean(-5), 0)
        XCTAssertEqual(TimerSeconds.clean(Double.nan), 0)
    }
}
