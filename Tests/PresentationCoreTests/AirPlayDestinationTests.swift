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

    func testAnOfflineReceiverIsNotChosen() {
        let receivers = [AirPlayReceiver(id: "off", name: "Balcony", isAvailable: false)]
        XCTAssertNil(AirPlayDestination.config(preferred: nil, receivers: receivers))
        XCTAssertEqual(AirPlayDestination.label(preferred: nil, receivers: receivers, routePickerAvailable: true), "AirPlay screen")
    }

    func testFourKConfigKeepsTheReceiver() {
        let receivers = [AirPlayReceiver(id: "hall", name: "Hall")]
        let config = AirPlayDestination.config(preferred: "Hall", receivers: receivers, resolution: "4k", frameRate: 30)
        XCTAssertEqual(config?.name, "Hall")
        XCTAssertEqual(AirPlayResolution.size(for: config?.resolution).width, 3840)
        XCTAssertEqual(config?.frameRate, 30)
    }
}
