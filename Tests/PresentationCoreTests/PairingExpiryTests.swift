import XCTest
@testable import PresentationCore

final class PairingExpiryTests: XCTestCase {
    func testCodeLifetime() {
        XCTAssertTrue(PairingExpiry.isValid(issuedAt: 100, now: 100))
        XCTAssertTrue(PairingExpiry.isValid(issuedAt: 100, now: 399.9))
        XCTAssertFalse(PairingExpiry.isValid(issuedAt: 100, now: 400))
        XCTAssertFalse(PairingExpiry.isValid(issuedAt: 100, now: 99))
        XCTAssertFalse(PairingExpiry.isValid(issuedAt: 100, now: 150, lifetime: 30))
    }

    func testSecondsLeft() {
        XCTAssertEqual(PairingExpiry.secondsLeft(issuedAt: 100, now: 100), 300)
        XCTAssertEqual(PairingExpiry.secondsLeft(issuedAt: 100, now: 399.5), 1)
        XCTAssertEqual(PairingExpiry.secondsLeft(issuedAt: 100, now: 400), 0)
        XCTAssertEqual(PairingExpiry.secondsLeft(issuedAt: 100, now: 900), 0)
        XCTAssertEqual(PairingExpiry.secondsLeft(issuedAt: 100, now: 110, lifetime: 30), 20)
    }
}
