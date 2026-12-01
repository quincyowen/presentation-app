import XCTest
@testable import PresentationCore

final class FrameRatePartsTests: XCTestCase {
	func testValidRates() {
		XCTAssertTrue(FrameRateParts.isValid(numerator: 60, denominator: 1))
		XCTAssertTrue(FrameRateParts.isValid(numerator: 60000, denominator: 1001))
		XCTAssertTrue(FrameRateParts.isValid(numerator: 30000, denominator: 1001))
		XCTAssertTrue(FrameRateParts.isValid(numerator: 240, denominator: 1))
	}

	func testInvalidRates() {
		XCTAssertFalse(FrameRateParts.isValid(numerator: 60, denominator: 2))
		XCTAssertFalse(FrameRateParts.isValid(numerator: 0, denominator: 1))
		XCTAssertFalse(FrameRateParts.isValid(numerator: -30, denominator: 1))
		XCTAssertFalse(FrameRateParts.isValid(numerator: 300, denominator: 1))
		XCTAssertFalse(FrameRateParts.isValid(numerator: 500, denominator: 1001))
	}
}
