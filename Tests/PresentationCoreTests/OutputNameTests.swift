import XCTest
@testable import PresentationCore

final class OutputNameTests: XCTestCase {
	func testNames() {
		XCTAssertEqual(OutputName.clean(" Lyrics "), "Lyrics")
		XCTAssertEqual(OutputName.clean(String(repeating: "a", count: 80)), String(repeating: "a", count: 60))
	}

	func testMissingIsOutput() {
		XCTAssertEqual(OutputName.clean(nil), "Output")
		XCTAssertEqual(OutputName.clean("  "), "Output")
	}
}
