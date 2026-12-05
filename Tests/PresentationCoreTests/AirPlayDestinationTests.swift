import XCTest
@testable import PresentationCore

final class AirPlayDestinationTests: XCTestCase {
    func testDestinationUsesAKnownReceiverWithoutADevice() {
        let receivers = [
            AirPlayReceiver(id: "lobby", name: "Lobby", isAvailable: true),
            AirPlayReceiver(id: "off", name: "Balcony", isAvailable: false),
        ]
        XCTAssertEqual(AirPlayDestination.label(preferred: nil, receivers: receivers, routePickerAvailable: false), "Lobby")
        let config = AirPlayDestination.config(preferred: "lobby", receivers: receivers)
        XCTAssertEqual(config?.receiverID, "lobby")
        XCTAssertEqual(config?.resolution, "1080p")
        XCTAssertEqual(AirPlayResolution.size(for: config?.resolution).width, 1920)
        XCTAssertNil(AirPlayDestination.config(preferred: "missing", receivers: receivers))
    }

    func testRoutePickerStandsInWhenNoScreenIsListed() {
        XCTAssertEqual(AirPlayDestination.label(preferred: nil, receivers: [], routePickerAvailable: true), "AirPlay screen")
        XCTAssertEqual(AirPlayDestination.label(preferred: nil, receivers: [], routePickerAvailable: false), "No AirPlay screen")
    }
}
