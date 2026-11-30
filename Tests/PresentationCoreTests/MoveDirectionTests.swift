import XCTest
@testable import PresentationCore

final class MoveDirectionTests: XCTestCase {
    func testNegativeIsUp() {
        XCTAssertEqual(MoveDirection.clean(-5), -1)
        XCTAssertEqual(MoveDirection.clean(-1), -1)
    }

    func testEverythingElseIsDown() {
        XCTAssertEqual(MoveDirection.clean(nil), 1)
        XCTAssertEqual(MoveDirection.clean(0), 1)
        XCTAssertEqual(MoveDirection.clean(3), 1)
    }
}
