import XCTest
@testable import PresentationCore

final class AirPlayConfigCleanerTests: XCTestCase {
    func testSettingsAreCleaned() {
        XCTAssertEqual(AirPlayConfigCleaner.clean(["receiver": " tv-1 ", "name": " Lobby TV ", "resolution": "4K", "frame_rate": 60]), AirPlayConfig(receiverID: "tv-1", name: "Lobby TV", resolution: "4k", frameRate: 60))
        XCTAssertEqual(AirPlayConfigCleaner.clean(["receiver": "tv-1"]), AirPlayConfig(receiverID: "tv-1", name: "AirPlay", resolution: "1080p", frameRate: 30))
        XCTAssertEqual(AirPlayConfigCleaner.clean(["receiver": "tv-1", "resolution": "8k", "frame_rate": 24]), AirPlayConfig(receiverID: "tv-1", name: "AirPlay", resolution: "1080p", frameRate: 30))
    }

    func testReceiverIsRequired() {
        XCTAssertNil(AirPlayConfigCleaner.clean([:]))
        XCTAssertNil(AirPlayConfigCleaner.clean(["receiver": "  "]))
        XCTAssertNil(AirPlayConfigCleaner.clean(["receiver": 5]))
    }
}
