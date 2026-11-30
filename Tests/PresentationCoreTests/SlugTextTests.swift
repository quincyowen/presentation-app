import XCTest
@testable import PresentationCore

final class SlugTextTests: XCTestCase {
    func testNamesBecomeDashedWords() {
        XCTAssertEqual(SlugText.dashed("Sunday Services"), "sunday-services")
        XCTAssertEqual(SlugText.dashed("  Kids' Ministry!! "), "kids-ministry")
        XCTAssertEqual(SlugText.dashed("Youth_Night 2027"), "youth-night-2027")
        XCTAssertEqual(SlugText.dashed("Café Night"), "caf-night")
    }

    func testNothingLeftIsEmpty() {
        XCTAssertEqual(SlugText.dashed("---"), "")
        XCTAssertEqual(SlugText.dashed(""), "")
        XCTAssertEqual(SlugText.dashed(" !! "), "")
    }
}
