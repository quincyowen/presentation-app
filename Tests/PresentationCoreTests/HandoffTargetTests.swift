import XCTest
@testable import PresentationCore

final class HandoffTargetTests: XCTestCase {
    func testSameKindAndSizeDecide() {
        let lost = OutputSnapshot(id: "main", name: "Main", kind: .physicalDisplay)
        let lobby = OutputSnapshot(id: "lobby", name: "Lobby", kind: .ndiFull, width: 3840, height: 2160)
        let stage = OutputSnapshot(id: "stage", name: "Stage", kind: .physicalDisplay, width: 1280, height: 720)
        let chapel = OutputSnapshot(id: "chapel", name: "Chapel", kind: .physicalDisplay)
        let web = OutputSnapshot(id: "web", name: "Web", kind: .window)
        XCTAssertEqual(HandoffTarget.pick(lost: lost, candidates: [lobby, stage, chapel])?.id, "chapel")
        XCTAssertEqual(HandoffTarget.pick(lost: lost, candidates: [web, lobby])?.id, "lobby")
        let beta = OutputSnapshot(id: "b", name: "beta", kind: .physicalDisplay)
        let alpha = OutputSnapshot(id: "a", name: "Alpha", kind: .physicalDisplay)
        XCTAssertEqual(HandoffTarget.pick(lost: lost, candidates: [beta, alpha])?.id, "a")
    }

    func testUnusableCandidatesGiveNil() {
        let lost = OutputSnapshot(id: "main", name: "Main", kind: .physicalDisplay)
        let off = OutputSnapshot(id: "off", name: "Off", kind: .physicalDisplay, enabled: false)
        let gone = OutputSnapshot(id: "gone", name: "Gone", kind: .physicalDisplay, available: false)
        XCTAssertNil(HandoffTarget.pick(lost: lost, candidates: [lost, off, gone]))
        XCTAssertNil(HandoffTarget.pick(lost: lost, candidates: []))
    }
}
