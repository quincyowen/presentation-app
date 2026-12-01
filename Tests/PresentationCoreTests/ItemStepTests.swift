import XCTest
@testable import PresentationCore

final class ItemStepTests: XCTestCase {
    func testInsideThePlan() {
        XCTAssertEqual(ItemStep.target(current: 0, step: 1, count: 3), 1)
        XCTAssertEqual(ItemStep.target(current: 2, step: -1, count: 3), 1)
    }

    func testPastTheEnds() {
        XCTAssertNil(ItemStep.target(current: 2, step: 1, count: 3))
        XCTAssertNil(ItemStep.target(current: 0, step: -1, count: 3))
        XCTAssertNil(ItemStep.target(current: 0, step: 1, count: 0))
    }
}
