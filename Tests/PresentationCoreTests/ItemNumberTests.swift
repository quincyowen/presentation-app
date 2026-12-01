import XCTest
@testable import PresentationCore

final class ItemNumberTests: XCTestCase {
    func testNumbers() {
        XCTAssertEqual(ItemNumber.parse("0"), 0)
        XCTAssertEqual(ItemNumber.parse("12"), 12)
    }

    func testNotNumbers() {
        XCTAssertNil(ItemNumber.parse("-1"))
        XCTAssertNil(ItemNumber.parse("x"))
        XCTAssertNil(ItemNumber.parse(""))
        XCTAssertNil(ItemNumber.parse(" 2"))
    }
}
