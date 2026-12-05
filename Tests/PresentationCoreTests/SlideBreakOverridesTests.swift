import XCTest
@testable import PresentationCore

final class SlideBreakOverridesTests: XCTestCase {
    private let five = ["a", "b", "c", "d", "e"]

    func testBreaksForceNewSlides() {
        XCTAssertEqual(SlideBreakOverrides.slides(lines: five, linesPerSlide: 2, breaks: []), [["a", "b"], ["c", "d"], ["e"]])
        XCTAssertEqual(SlideBreakOverrides.slides(lines: five, linesPerSlide: 2, breaks: [1]), [["a"], ["b", "c"], ["d", "e"]])
        XCTAssertEqual(SlideBreakOverrides.slides(lines: five, linesPerSlide: 2, breaks: [0, 9, 3]), [["a", "b"], ["c"], ["d", "e"]])
    }

    func testEdgeSizes() {
        XCTAssertEqual(SlideBreakOverrides.slides(lines: ["x", "y"], linesPerSlide: 0, breaks: []), [["x"], ["y"]])
        XCTAssertEqual(SlideBreakOverrides.slides(lines: [], linesPerSlide: 2, breaks: [1]), [])
        XCTAssertEqual(SlideBreakOverrides.slides(lines: ["a", "b", "c", "d"], linesPerSlide: 3, breaks: [2, 2]), [["a", "b"], ["c", "d"]])
    }
}
