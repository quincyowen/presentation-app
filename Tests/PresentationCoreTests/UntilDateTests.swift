import XCTest
@testable import PresentationCore

final class UntilDateTests: XCTestCase {
	func testCompanionAndPlainTimes() {
		XCTAssertEqual(UntilDate.parse("2026-12-01T05:59:00.000Z")?.timeIntervalSince1970, 1796104740)
		XCTAssertEqual(UntilDate.parse("2026-12-01T05:59:00Z")?.timeIntervalSince1970, 1796104740)
		XCTAssertEqual(UntilDate.parse(" 2026-12-01T05:59:00.500Z ")?.timeIntervalSince1970, 1796104740.5)
	}

	func testOtherTextIsNil() {
		XCTAssertNil(UntilDate.parse("10:30"))
		XCTAssertNil(UntilDate.parse(""))
		XCTAssertNil(UntilDate.parse(nil))
	}
}
