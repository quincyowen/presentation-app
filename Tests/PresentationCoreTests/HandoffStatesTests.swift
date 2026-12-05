import XCTest
@testable import PresentationCore

final class HandoffStatesTests: XCTestCase {
    func testDropHandoffAndRestore() {
        var state = HandoffState.online
        state = HandoffStates.next(state, .deviceLost)
        XCTAssertEqual(state, .lost)
        state = HandoffStates.next(state, .handedOff)
        XCTAssertEqual(state, .handedOff)
        state = HandoffStates.next(state, .deviceBack)
        XCTAssertEqual(state, .restoring)
        state = HandoffStates.next(state, .restored)
        XCTAssertEqual(state, .online)
    }

    func testShortDropsAndRepeatedEvents() {
        XCTAssertEqual(HandoffStates.next(.lost, .deviceBack), .online)
        XCTAssertEqual(HandoffStates.next(.restoring, .deviceLost), .handedOff)
        XCTAssertEqual(HandoffStates.next(.online, .restored), .online)
        XCTAssertEqual(HandoffStates.next(.handedOff, .deviceLost), .handedOff)
        XCTAssertEqual(HandoffStates.next(.lost, .deviceLost), .lost)
    }
}
