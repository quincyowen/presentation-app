import XCTest
@testable import PresentationCore

final class ClockTextTests: XCTestCase {
    func testPositiveRoundsDown() {
        XCTAssertEqual(ClockText.format(0), "0:00")
        XCTAssertEqual(ClockText.format(5.9), "0:05")
        XCTAssertEqual(ClockText.format(59.99), "0:59")
        XCTAssertEqual(ClockText.format(60), "1:00")
        XCTAssertEqual(ClockText.format(3725), "62:05")
    }

    func testNegativeRoundsUpWithSign() {
        XCTAssertEqual(ClockText.format(-0.2), "-0:01")
        XCTAssertEqual(ClockText.format(-61), "-1:01")
        XCTAssertEqual(ClockText.format(-60), "-1:00")
    }
}
