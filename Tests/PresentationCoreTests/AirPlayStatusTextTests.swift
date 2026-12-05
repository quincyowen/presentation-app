import XCTest
@testable import PresentationCore

final class AirPlayStatusTextTests: XCTestCase {
    func testStatesWithAReceiver() {
        XCTAssertEqual(AirPlayStatusText.label(state: "connecting", receiver: "Lobby TV"), "Connecting to Lobby TV")
        XCTAssertEqual(AirPlayStatusText.label(state: " Connected ", receiver: " Lobby TV "), "Lobby TV (AirPlay)")
        XCTAssertEqual(AirPlayStatusText.label(state: "lost", receiver: "Lobby TV"), "Lobby TV lost")
        XCTAssertEqual(AirPlayStatusText.label(state: "idle", receiver: "Lobby TV"), "Lobby TV idle")
    }

    func testNoReceiver() {
        XCTAssertEqual(AirPlayStatusText.label(state: "connected", receiver: "  "), "No AirPlay receiver")
        XCTAssertEqual(AirPlayStatusText.label(state: "lost", receiver: ""), "No AirPlay receiver")
    }
}
