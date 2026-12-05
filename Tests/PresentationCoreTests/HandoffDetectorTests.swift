import XCTest
@testable import PresentationCore

final class HandoffDetectorTests: XCTestCase {
    func testDroppedAndMissingOutputsAreFound() {
        let previous = [
            OutputSnapshot(id: "A", name: "Main", kind: .physicalDisplay),
            OutputSnapshot(id: "B", name: "Lobby", kind: .physicalDisplay),
            OutputSnapshot(id: "C", name: "Old", kind: .physicalDisplay, available: false),
            OutputSnapshot(id: "D", name: "Off", kind: .physicalDisplay, enabled: false),
        ]
        var current = previous
        current[1].available = false
        current[2].available = true
        XCTAssertEqual(HandoffDetector.lostOutputs(previous: previous, current: current), ["B"])
        XCTAssertEqual(HandoffDetector.lostOutputs(previous: previous, current: [previous[0]]), ["B"])
    }

    func testNothingLost() {
        let previous = [OutputSnapshot(id: "A", name: "Main", kind: .ndiFull), OutputSnapshot(id: "B", name: "Lobby", kind: .window)]
        XCTAssertEqual(HandoffDetector.lostOutputs(previous: previous, current: previous), [])
        XCTAssertEqual(HandoffDetector.lostOutputs(previous: previous, current: []), ["A", "B"])
        XCTAssertEqual(HandoffDetector.lostOutputs(previous: [], current: previous), [])
    }
}
