import XCTest
@testable import PresentationCore

final class PairingTokenTests: XCTestCase {
    func testTokensAreHex() {
        XCTAssertEqual(PairingToken.make(from: [UInt8](repeating: 0, count: 32)), String(repeating: "0", count: 64))
        XCTAssertEqual(PairingToken.make(from: [UInt8](0..<32)), "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f")
        XCTAssertNil(PairingToken.make(from: [UInt8](repeating: 1, count: 31)))
        XCTAssertNil(PairingToken.make(from: [UInt8](repeating: 1, count: 33)))
    }

    func testWellFormedCheck() {
        XCTAssertTrue(PairingToken.isWellFormed(String(repeating: "a", count: 64)))
        XCTAssertFalse(PairingToken.isWellFormed(String(repeating: "a", count: 63)))
        XCTAssertFalse(PairingToken.isWellFormed(String(repeating: "a", count: 65)))
        XCTAssertFalse(PairingToken.isWellFormed(String(repeating: "a", count: 63) + "A"))
        XCTAssertFalse(PairingToken.isWellFormed(String(repeating: "a", count: 63) + "g"))
        XCTAssertFalse(PairingToken.isWellFormed(nil))
        XCTAssertTrue(PairingToken.isWellFormed(PairingToken.make(from: [UInt8](0..<32))))
        XCTAssertTrue(PairingToken.isWellFormed(String(repeating: "0a", count: 32)))
        XCTAssertFalse(PairingToken.isWellFormed(String(repeating: "0", count: 63) + "G"))
    }
}
