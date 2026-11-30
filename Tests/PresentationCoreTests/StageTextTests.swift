import XCTest
@testable import PresentationCore

final class StageTextTests: XCTestCase {
    func testTrims() {
        XCTAssertEqual(StageText.clean("  Wrap up  "), "Wrap up")
        XCTAssertEqual(StageText.clean("\n Hi \n"), "Hi")
        XCTAssertEqual(StageText.clean(""), "")
    }

    func testCuts() {
        XCTAssertEqual(StageText.clean(String(repeating: "a", count: 200)), String(repeating: "a", count: 140))
    }
}
