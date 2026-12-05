import XCTest
@testable import PresentationCore

final class LyricRulesSummaryTests: XCTestCase {
    func testDefaultAndFullSummaries() {
        XCTAssertEqual(LyricRulesSummary.text(LyricRules()), "2 lines per slide, chords removed")
        XCTAssertEqual(LyricRulesSummary.text(LyricRules(linesPerSlide: 1, maxLineLength: 40, textStyle: "upper", stripChords: false, blankLinesBreakSlides: false)), "1 line per slide, wrap at 40, UPPER CASE, blank lines ignored")
    }

    func testTextStyles() {
        XCTAssertEqual(LyricRulesSummary.text(LyricRules(textStyle: "Sentence")), "2 lines per slide, Sentence case, chords removed")
        XCTAssertEqual(LyricRulesSummary.text(LyricRules(linesPerSlide: 4, textStyle: "lower", stripChords: false)), "4 lines per slide, lower case")
        XCTAssertEqual(LyricRulesSummary.text(LyricRules(textStyle: "shout", stripChords: false)), "2 lines per slide")
    }
}
