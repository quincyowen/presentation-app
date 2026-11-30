import XCTest
@testable import PresentationCore

final class AutoAdvanceTests: XCTestCase {
    func testOff() {
        XCTAssertEqual(AutoAdvance.seconds(from: nil), 0)
        XCTAssertEqual(AutoAdvance.seconds(from: 0), 0)
        XCTAssertEqual(AutoAdvance.seconds(from: -4), 0)
        XCTAssertEqual(AutoAdvance.seconds(from: .nan), 0)
        XCTAssertEqual(AutoAdvance.seconds(from: .infinity), 0)
    }

    func testClamped() {
        XCTAssertEqual(AutoAdvance.seconds(from: 0.2), 1)
        XCTAssertEqual(AutoAdvance.seconds(from: 8.5), 8.5)
        XCTAssertEqual(AutoAdvance.seconds(from: 9000), 600)
    }
}
