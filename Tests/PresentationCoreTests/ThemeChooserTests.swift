import XCTest
@testable import PresentationCore

final class ThemeChooserTests: XCTestCase {
    private let rules = [
        ThemeRule(itemType: "*", output: "*", theme: "Default"),
        ThemeRule(itemType: "song", output: "*", theme: "Lyrics"),
        ThemeRule(itemType: "scripture", output: "*", theme: "Scripture"),
        ThemeRule(itemType: "*", output: "stream", theme: "LowerThird"),
        ThemeRule(itemType: "song", output: "stream", theme: "Lyrics LT"),
    ]

    func testMostSpecificRuleWins() {
        XCTAssertEqual(ThemeChooser.theme(itemType: " Song ", output: "Stream", rules: rules), "Lyrics LT")
        XCTAssertEqual(ThemeChooser.theme(itemType: "song", output: "audience", rules: rules), "Lyrics")
        XCTAssertEqual(ThemeChooser.theme(itemType: "announcement", output: "stream", rules: rules), "LowerThird")
        XCTAssertEqual(ThemeChooser.theme(itemType: "video", output: "audience", rules: rules), "Default")
    }

    func testNoMatchAndTies() {
        XCTAssertNil(ThemeChooser.theme(itemType: "song", output: "x", rules: []))
        XCTAssertEqual(ThemeChooser.theme(itemType: "song", output: "a", rules: [ThemeRule(itemType: "song", output: "a", theme: "One"), ThemeRule(itemType: "song", output: "a", theme: "Two")]), "One")
        XCTAssertNil(ThemeChooser.theme(itemType: "song", output: "a", rules: [ThemeRule(itemType: "video", output: "*", theme: "V")]))
    }
}
