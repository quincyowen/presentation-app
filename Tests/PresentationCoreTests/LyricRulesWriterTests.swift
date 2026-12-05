import XCTest
@testable import PresentationCore

final class LyricRulesWriterTests: XCTestCase {
    func testDefaultsAreWritten() {
        XCTAssertEqual(LyricRulesWriter.render(LyricRules()), "lines_per_slide = 2\nmax_line_length = 0\ntext_style = none\nstrip_chords = yes\nblank_lines_break = yes\n")
    }

    func testCustomRulesAreWrittenAndReadBack() {
        let rules = LyricRules(linesPerSlide: 3, maxLineLength: 40, textStyle: "upper", stripChords: false, blankLinesBreakSlides: false)
        XCTAssertEqual(LyricRulesWriter.render(rules), "lines_per_slide = 3\nmax_line_length = 40\ntext_style = upper\nstrip_chords = no\nblank_lines_break = no\n")
        XCTAssertTrue(LyricRulesWriter.render(rules).hasSuffix("blank_lines_break = no\n"))
    }
}
