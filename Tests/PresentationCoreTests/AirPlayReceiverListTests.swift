import XCTest
@testable import PresentationCore

final class AirPlayReceiverListTests: XCTestCase {
    func testScanResultsAreMerged() {
        let old = [AirPlayReceiver(id: "a", name: "Lobby TV"), AirPlayReceiver(id: "b", name: "Atrium")]
        let found = [AirPlayReceiver(id: "b", name: "Atrium TV"), AirPlayReceiver(id: "c", name: "Chapel")]
        let merged = AirPlayReceiverList.merge(old: old, found: found)
        XCTAssertEqual(merged, [
            AirPlayReceiver(id: "b", name: "Atrium TV", isAvailable: true),
            AirPlayReceiver(id: "c", name: "Chapel", isAvailable: true),
            AirPlayReceiver(id: "a", name: "Lobby TV", isAvailable: false),
        ])
    }

    func testEmptyListsAndRepeats() {
        XCTAssertEqual(AirPlayReceiverList.merge(old: [], found: []), [])
        let twice = AirPlayReceiverList.merge(old: [AirPlayReceiver(id: "a", name: "Z")], found: [AirPlayReceiver(id: "a", name: "A", model: "AppleTV6,2")])
        XCTAssertEqual(twice, [AirPlayReceiver(id: "a", name: "A", model: "AppleTV6,2", isAvailable: true)])
    }
}
