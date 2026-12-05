import XCTest
@testable import PresentationCore

final class AirPlayPickerTests: XCTestCase {
    func testPreferredReceiverWins() {
        let a = AirPlayReceiver(id: "a", name: "Lobby TV")
        let b = AirPlayReceiver(id: "b", name: "Atrium")
        let c = AirPlayReceiver(id: "c", name: "Chapel", isAvailable: false)
        XCTAssertEqual(AirPlayPicker.pick(preferred: "a", receivers: [a, b, c]), a)
        XCTAssertEqual(AirPlayPicker.pick(preferred: " lobby tv ", receivers: [a, b, c]), a)
        XCTAssertEqual(AirPlayPicker.pick(preferred: nil, receivers: [a, b, c]), b)
    }

    func testUnavailableOrUnknownGivesNil() {
        let a = AirPlayReceiver(id: "a", name: "Lobby TV")
        let c = AirPlayReceiver(id: "c", name: "Chapel", isAvailable: false)
        XCTAssertNil(AirPlayPicker.pick(preferred: "c", receivers: [a, c]))
        XCTAssertNil(AirPlayPicker.pick(preferred: "chapel", receivers: [a, c]))
        XCTAssertNil(AirPlayPicker.pick(preferred: "zzz", receivers: [a, c]))
        XCTAssertNil(AirPlayPicker.pick(preferred: nil, receivers: [c]))
        XCTAssertNil(AirPlayPicker.pick(preferred: "a", receivers: []))
    }
}
