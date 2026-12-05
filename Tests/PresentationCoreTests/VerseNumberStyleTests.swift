import XCTest
@testable import PresentationCore

final class VerseNumberStyleTests: XCTestCase {
    func testSuperscript() {
        XCTAssertEqual(VerseNumberStyle.superscript(16), "¹⁶")
        XCTAssertEqual(VerseNumberStyle.superscript(0), "⁰")
        XCTAssertEqual(VerseNumberStyle.superscript(-3), "")
    }

    func testLines() {
        XCTAssertEqual(VerseNumberStyle.line(number: 3, text: " For God ", style: "Superscript"), "³For God")
        XCTAssertEqual(VerseNumberStyle.line(number: 3, text: "For God", style: "bracket"), "[3] For God")
        XCTAssertEqual(VerseNumberStyle.line(number: 3, text: "For God", style: "plain"), "3 For God")
        XCTAssertEqual(VerseNumberStyle.line(number: 3, text: "For God", style: "none"), "For God")
        XCTAssertEqual(VerseNumberStyle.line(number: 3, text: "For God", style: "xyz"), "For God")
    }
}
