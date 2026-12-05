import XCTest
@testable import PresentationCore

final class AirPlayRoutingTests: XCTestCase {
    func testKeepsGoodAssignmentsAndFillsTheRest() {
        let receivers = [AirPlayReceiver(id: "a", name: "Lobby TV"), AirPlayReceiver(id: "b", name: "Atrium"), AirPlayReceiver(id: "c", name: "Chapel", isAvailable: false)]
        XCTAssertEqual(AirPlayRouting.assign(outputIDs: ["o1", "o2", "o3"], receivers: receivers, existing: ["o1": "a"]), ["o1": "a", "o2": "b"])
    }

    func testDroppedReceiversAndUnknownOutputsAreReassigned() {
        let receivers = [AirPlayReceiver(id: "a", name: "Lobby TV"), AirPlayReceiver(id: "b", name: "Atrium"), AirPlayReceiver(id: "c", name: "Chapel", isAvailable: false)]
        XCTAssertEqual(AirPlayRouting.assign(outputIDs: ["o1", "o2"], receivers: receivers, existing: ["o1": "c", "zz": "a"]), ["o1": "b", "o2": "a"])
        XCTAssertEqual(AirPlayRouting.assign(outputIDs: [], receivers: receivers, existing: ["o1": "a"]), [:])
    }
}
