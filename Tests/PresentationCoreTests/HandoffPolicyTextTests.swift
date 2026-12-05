import XCTest
@testable import PresentationCore

final class HandoffPolicyTextTests: XCTestCase {
    func testAutoAndOff() {
        XCTAssertEqual(HandoffPolicyText.parse("Auto"), .auto)
        XCTAssertEqual(HandoffPolicyText.parse(" automatic "), .auto)
        XCTAssertEqual(HandoffPolicyText.parse("ON"), .auto)
        XCTAssertEqual(HandoffPolicyText.parse("off"), .off)
        XCTAssertEqual(HandoffPolicyText.parse("Manual"), .off)
    }

    func testAskIsTheDefault() {
        XCTAssertEqual(HandoffPolicyText.parse("ask"), .ask)
        XCTAssertEqual(HandoffPolicyText.parse(""), .ask)
        XCTAssertEqual(HandoffPolicyText.parse(nil), .ask)
        XCTAssertEqual(HandoffPolicyText.parse("banana"), .ask)
    }
}
