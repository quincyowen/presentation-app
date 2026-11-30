import XCTest
@testable import PresentationCore

final class SlideIndexTests: XCTestCase {
    func testEmptyServiceIsZero() {
        XCTAssertEqual(SlideIndex.clamp(-3, count: 0), 0)
        XCTAssertEqual(SlideIndex.clamp(4, count: -1), 0)
    }

    func testClampsIntoRange() {
        XCTAssertEqual(SlideIndex.clamp(-1, count: 3), 0)
        XCTAssertEqual(SlideIndex.clamp(1, count: 3), 1)
        XCTAssertEqual(SlideIndex.clamp(5, count: 3), 2)
    }
}
