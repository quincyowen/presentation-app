import XCTest
@testable import PresentationCore

final class OutputKindNamesTests: XCTestCase {
    func testKnownNames() {
        XCTAssertEqual(OutputKindNames.canonical("NDI"), "ndiFull")
        XCTAssertEqual(OutputKindNames.canonical("NDI HX3"), "ndiHX3")
        XCTAssertEqual(OutputKindNames.canonical("Air Play"), "airPlay")
        XCTAssertEqual(OutputKindNames.canonical("apple-tv"), "airPlay")
        XCTAssertEqual(OutputKindNames.canonical("Physical_Display"), "physicalDisplay")
        XCTAssertEqual(OutputKindNames.canonical("DeckLink SDI"), "decklink")
    }

    func testUnknownNamesAreNil() {
        XCTAssertNil(OutputKindNames.canonical("banana"))
        XCTAssertNil(OutputKindNames.canonical(""))
        XCTAssertNil(OutputKindNames.canonical(nil))
    }
}
