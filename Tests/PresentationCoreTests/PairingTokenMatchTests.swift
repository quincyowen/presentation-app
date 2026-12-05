import XCTest
@testable import PresentationCore

final class PairingTokenMatchTests: XCTestCase {
    func testEqualAndDifferentTokens() {
        XCTAssertTrue(PairingTokenMatch.matches("abc", "abc"))
        XCTAssertFalse(PairingTokenMatch.matches("abc", "abd"))
        XCTAssertFalse(PairingTokenMatch.matches("Abc", "abc"))
        XCTAssertFalse(PairingTokenMatch.matches("abc", "abcd"))
    }

    func testMissingAndEmptyTokensNeverMatch() {
        XCTAssertFalse(PairingTokenMatch.matches("", ""))
        XCTAssertFalse(PairingTokenMatch.matches(nil, "abc"))
        XCTAssertFalse(PairingTokenMatch.matches("abc", nil))
        XCTAssertFalse(PairingTokenMatch.matches(nil, nil))
    }
}
