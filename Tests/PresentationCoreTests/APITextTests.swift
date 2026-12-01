import XCTest
@testable import PresentationCore

final class APITextTests: XCTestCase {
    func testStringsAreTrimmed() {
        XCTAssertEqual(APIText.clean(" Hi "), "Hi")
        XCTAssertEqual(APIText.clean("\n Look 2 \n"), "Look 2")
        XCTAssertEqual(APIText.clean(""), "")
    }

    func testOtherValuesAreEmpty() {
        XCTAssertEqual(APIText.clean(nil), "")
        XCTAssertEqual(APIText.clean(5), "")
        XCTAssertEqual(APIText.clean(["a"]), "")
    }
}
