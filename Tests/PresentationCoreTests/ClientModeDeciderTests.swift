import XCTest
@testable import PresentationCore

final class ClientModeDeciderTests: XCTestCase {
    func testDecide() {
        XCTAssertEqual(ClientModeDecider.decide(prefersStandalone: true, hasSavedHost: true, hostReachable: true, failedAttempts: 0), .standalone)
        XCTAssertEqual(ClientModeDecider.decide(prefersStandalone: false, hasSavedHost: false, hostReachable: true, failedAttempts: 0), .pairing)
        XCTAssertEqual(ClientModeDecider.decide(prefersStandalone: false, hasSavedHost: true, hostReachable: true, failedAttempts: 9), .remote)
        XCTAssertEqual(ClientModeDecider.decide(prefersStandalone: false, hasSavedHost: true, hostReachable: false, failedAttempts: 3), .standalone)
        XCTAssertEqual(ClientModeDecider.decide(prefersStandalone: false, hasSavedHost: true, hostReachable: false, failedAttempts: 2), .remote)
    }

    func testBanners() {
        XCTAssertEqual(ClientModeDecider.banner(.remote, hostName: " Booth Mac "), "Controlling Booth Mac")
        XCTAssertEqual(ClientModeDecider.banner(.remote, hostName: ""), "Controlling your Mac")
        XCTAssertEqual(ClientModeDecider.banner(.standalone, hostName: "x"), "Standalone mode: running on this device")
        XCTAssertEqual(ClientModeDecider.banner(.pairing, hostName: "x"), "Pair with a Mac to use Remote mode")
    }
}
