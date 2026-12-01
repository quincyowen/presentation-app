import XCTest
@testable import PresentationCore

final class NDIGroupsTests: XCTestCase {
	func testGroupsAreTidied() {
		XCTAssertEqual(NDIGroups.clean(" Public , Booth,,Public "), "Public,Booth")
		XCTAssertEqual(NDIGroups.clean("Stage"), "Stage")
	}

	func testEmptyLists() {
		XCTAssertEqual(NDIGroups.clean(nil), "")
		XCTAssertEqual(NDIGroups.clean(" , "), "")
	}
}
