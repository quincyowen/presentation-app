import XCTest
@testable import PresentationCore

final class AlphaModeAPITests: XCTestCase {
    func testPremultipliedNames() {
        XCTAssertEqual(AlphaMode(apiValue: "premultiplied"), .premultiplied)
        XCTAssertEqual(AlphaMode(apiValue: " Premultiplied "), .premultiplied)
        XCTAssertEqual(AlphaMode(apiValue: "PRE"), .premultiplied)
    }

    func testEverythingElseIsStraight() {
        XCTAssertEqual(AlphaMode(apiValue: "straight"), .straight)
        XCTAssertEqual(AlphaMode(apiValue: nil), .straight)
        XCTAssertEqual(AlphaMode(apiValue: "premult"), .straight)
    }
}
