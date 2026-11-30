import XCTest
@testable import PresentationCore

final class SlideCounterTests: XCTestCase {
    func testCounts() {
        XCTAssertEqual(SlideCounter.text(index: 2, count: 12), "3 of 12")
        XCTAssertEqual(SlideCounter.text(index: 0, count: 1), "1 of 1")
    }

    func testIndexIsClamped() {
        XCTAssertEqual(SlideCounter.text(index: -3, count: 5), "1 of 5")
        XCTAssertEqual(SlideCounter.text(index: 9, count: 5), "5 of 5")
    }

    func testNoSlides() {
        XCTAssertEqual(SlideCounter.text(index: 0, count: 0), "")
        XCTAssertEqual(SlideCounter.text(index: 2, count: -1), "")
    }
}
