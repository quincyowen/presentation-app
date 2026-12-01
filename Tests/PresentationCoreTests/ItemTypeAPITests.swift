import XCTest
@testable import PresentationCore

final class ItemTypeAPITests: XCTestCase {
	func testKnownTypes() {
		XCTAssertEqual(ItemType(apiValue: "song"), .song)
		XCTAssertEqual(ItemType(apiValue: " Sermon "), .sermon)
		XCTAssertEqual(ItemType(apiValue: "MEDIA"), .media)
		XCTAssertEqual(ItemType(apiValue: "other"), .other)
	}

	func testEverythingElseIsAnnouncement() {
		XCTAssertEqual(ItemType(apiValue: "video"), .announcement)
		XCTAssertEqual(ItemType(apiValue: nil), .announcement)
		XCTAssertEqual(ItemType(apiValue: ""), .announcement)
	}
}
