import XCTest
@testable import PresentationCore

final class LyricFormatterTests: XCTestCase {
    func testDefaultRulesStripChordsAndHeaders() {
        let chart = "[Verse 1]\n[C]Amazing [F]grace how sweet\n[G]the sound\n\n[Chorus]\nMy chains are gone\nI've been set free\nMy God my Savior"
        XCTAssertEqual(LyricFormatter.slides(chart: chart, rules: LyricRules()), [["Amazing grace how sweet", "the sound"], ["My chains are gone", "I've been set free"], ["My God my Savior"]])
        XCTAssertEqual(LyricFormatter.slides(chart: "[C] [G]\nHello", rules: LyricRules()), [["Hello"]])
    }

    func testWrapStyleAndKeptChords() {
        let rules = LyricRules(linesPerSlide: 3, maxLineLength: 16, textStyle: "upper", stripChords: false, blankLinesBreakSlides: false)
        XCTAssertEqual(LyricFormatter.slides(chart: "[C]Amazing grace how sweet the sound\n\nwas blind", rules: rules), [["[C]AMAZING GRACE", "HOW SWEET THE", "SOUND"], ["WAS BLIND"]])
        XCTAssertEqual(LyricFormatter.slides(chart: "", rules: LyricRules()), [])
    }
}
