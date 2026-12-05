import XCTest
@testable import PresentationCore

final class LyricSlidesTests: XCTestCase {
    func testBlankLinesStartANewSlide() {
        XCTAssertEqual(LyricSlides.group(["a", "b", "c", "", "d"], linesPerSlide: 2, blankLinesBreak: true), [["a", "b"], ["c"], ["d"]])
        XCTAssertEqual(LyricSlides.group(["a", "b", "c", "", "d"], linesPerSlide: 2, blankLinesBreak: false), [["a", "b"], ["c", "d"]])
    }

    func testSizeAndEmptyInput() {
        XCTAssertEqual(LyricSlides.group(["a", "b", "c"], linesPerSlide: 0, blankLinesBreak: true), [["a"], ["b"], ["c"]])
        XCTAssertEqual(LyricSlides.group([], linesPerSlide: 2, blankLinesBreak: true), [])
        XCTAssertEqual(LyricSlides.group(["", "  "], linesPerSlide: 2, blankLinesBreak: true), [])
    }
}
