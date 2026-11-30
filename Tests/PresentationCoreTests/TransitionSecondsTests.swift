import XCTest
@testable import PresentationCore

final class TransitionSecondsTests: XCTestCase {
    func testBadValuesAreZero() {
        XCTAssertEqual(TransitionSeconds.clean(nil), 0)
        XCTAssertEqual(TransitionSeconds.clean(.nan), 0)
        XCTAssertEqual(TransitionSeconds.clean(-0.5), 0)
    }

    func testCapsAtTen() {
        XCTAssertEqual(TransitionSeconds.clean(0.75), 0.75)
        XCTAssertEqual(TransitionSeconds.clean(25), 10)
    }
}
