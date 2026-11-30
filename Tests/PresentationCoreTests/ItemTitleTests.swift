import XCTest
@testable import PresentationCore

final class ItemTitleTests: XCTestCase {
    func testMissingIsItem() {
        XCTAssertEqual(ItemTitle.clean(nil), "Item")
        XCTAssertEqual(ItemTitle.clean("  "), "Item")
    }

    func testTrimsAndCuts() {
        XCTAssertEqual(ItemTitle.clean(" Welcome "), "Welcome")
        XCTAssertEqual(ItemTitle.clean(String(repeating: "a", count: 80)), String(repeating: "a", count: 60))
    }
}
