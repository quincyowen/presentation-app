import XCTest
@testable import PresentationCore

final class OutputKindAPITests: XCTestCase {
	func testNamesAndShortcuts() {
		XCTAssertEqual(OutputKind(apiValue: "ndiHX3"), .ndiHX3)
		XCTAssertEqual(OutputKind(apiValue: " NDIFULL "), .ndiFull)
		XCTAssertEqual(OutputKind(apiValue: "hx"), .ndiHX3)
		XCTAssertEqual(OutputKind(apiValue: "physicaldisplay"), .physicalDisplay)
		XCTAssertEqual(OutputKind(apiValue: "decklink"), .decklink)
	}

	func testEverythingElseIsNDIFull() {
		XCTAssertEqual(OutputKind(apiValue: "ndi"), .ndiFull)
		XCTAssertEqual(OutputKind(apiValue: "bogus"), .ndiFull)
		XCTAssertEqual(OutputKind(apiValue: nil), .ndiFull)
	}
}
