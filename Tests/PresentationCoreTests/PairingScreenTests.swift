import XCTest
@testable import PresentationCore

final class PairingScreenTests: XCTestCase {
    func testStates() {
        XCTAssertEqual(PairingScreen.state(code: "123456", expiresAt: 130.2, now: 100, pairedName: nil, error: nil), .showingCode(code: "123456", secondsLeft: 31))
        XCTAssertEqual(PairingScreen.state(code: "123456", expiresAt: 130, now: 100, pairedName: nil, error: "Denied"), .failed(message: "Denied"))
        XCTAssertEqual(PairingScreen.state(code: "123456", expiresAt: 130, now: 100, pairedName: " Judson's iPad ", error: " "), .paired(name: "Judson's iPad"))
        XCTAssertEqual(PairingScreen.state(code: "123456", expiresAt: 100, now: 100, pairedName: nil, error: nil), .failed(message: "Code expired"))
        XCTAssertEqual(PairingScreen.state(code: "123456", expiresAt: nil, now: 100, pairedName: nil, error: nil), .failed(message: "Code expired"))
        XCTAssertEqual(PairingScreen.state(code: " ", expiresAt: 130, now: 100, pairedName: nil, error: nil), .idle)
    }

    func testTitles() {
        XCTAssertEqual(PairingScreen.title(.idle), "Pair a remote")
        XCTAssertEqual(PairingScreen.title(.showingCode(code: "123456", secondsLeft: 31)), "Enter 123456 on your iPhone or iPad (31s)")
        XCTAssertEqual(PairingScreen.title(.paired(name: "iPad")), "Paired with iPad")
        XCTAssertEqual(PairingScreen.title(.failed(message: "Code expired")), "Pairing failed: Code expired")
    }
}
