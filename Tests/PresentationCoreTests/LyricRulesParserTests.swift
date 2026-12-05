import XCTest
@testable import PresentationCore

final class LyricRulesParserTests: XCTestCase {
    func testRulesAreRead() {
        let text = "# rules\nlines_per_slide = 2\nmax_line_length: 40\ntext_style = Upper\nstrip_chords = no\n"
        XCTAssertEqual(LyricRulesParser.parse(text), LyricRules(linesPerSlide: 2, maxLineLength: 40, textStyle: "upper", stripChords: false, blankLinesBreakSlides: true))
        XCTAssertEqual(LyricRulesParser.parse("lines_per_slide=4\nblank_lines_break=off"), LyricRules(linesPerSlide: 4, maxLineLength: 0, textStyle: "none", stripChords: true, blankLinesBreakSlides: false))
    }

    func testBadValuesAreIgnoredOrClamped() {
        let text = "lines_per_slide=20\nmax_line_length=5\ntext_style=shout\nblank_lines_break=maybe\nfoo=bar\njunk"
        XCTAssertEqual(LyricRulesParser.parse(text), LyricRules(linesPerSlide: 8, maxLineLength: 10, textStyle: "none", stripChords: true, blankLinesBreakSlides: true))
        XCTAssertEqual(LyricRulesParser.parse(nil), LyricRules())
        XCTAssertEqual(LyricRulesParser.parse(""), LyricRules())
    }
}
