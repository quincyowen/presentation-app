import XCTest
@testable import PresentationCore

final class ImportSlideNamesTests: XCTestCase {
    func testNames() {
        XCTAssertEqual(ImportSlideNames.names(titles: ["Welcome", nil, "  ", "x"], prefix: ""), ["Slide 1 - Welcome", "Slide 2", "Slide 3", "Slide 4 - x"])
        XCTAssertEqual(ImportSlideNames.names(titles: ["A"], prefix: " Deck "), ["Deck 1 - A"])
        XCTAssertEqual(ImportSlideNames.names(titles: [], prefix: "x"), [])
    }

    func testLongTitles() {
        let long = String(repeating: "a", count: 41)
        XCTAssertEqual(ImportSlideNames.names(titles: [long], prefix: ""), ["Slide 1 - " + String(repeating: "a", count: 39) + "…"])
        let exact = String(repeating: "b", count: 40)
        XCTAssertEqual(ImportSlideNames.names(titles: [exact], prefix: ""), ["Slide 1 - " + exact])
    }
}
