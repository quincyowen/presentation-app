import XCTest
@testable import PresentationCore

final class TransitionKindAPITests: XCTestCase {
    func testNamesAndSynonyms() {
        XCTAssertEqual(TransitionKind(apiValue: "cut"), .cut)
        XCTAssertEqual(TransitionKind(apiValue: "dissolve"), .dissolve)
        XCTAssertEqual(TransitionKind(apiValue: " Fade "), .dissolve)
        XCTAssertEqual(TransitionKind(apiValue: "crossfade"), .dissolve)
        XCTAssertEqual(TransitionKind(apiValue: "WIPE"), .wipe)
    }

    func testEverythingElseIsCut() {
        XCTAssertEqual(TransitionKind(apiValue: nil), .cut)
        XCTAssertEqual(TransitionKind(apiValue: ""), .cut)
        XCTAssertEqual(TransitionKind(apiValue: "spin"), .cut)
    }
}
