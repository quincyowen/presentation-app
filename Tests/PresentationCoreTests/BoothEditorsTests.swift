import XCTest
@testable import PresentationCore

final class BoothEditorsTests: XCTestCase {
    func testLookSaysWhichLayersAnOutputShows() {
        let layers = LookEdit.layers(shown: ["Slide", "background", "audio"])
        XCTAssertEqual(layers, [.background, .slide])
        XCTAssertEqual(LookEdit.sentence(output: "Main", layers: layers), "Main shows Background, Slide.")
        XCTAssertEqual(LookEdit.sentence(output: "Lobby", layers: []), "Lobby shows nothing.")
    }

    func testPropsTurnOnAndOff() {
        var props = PropDraft.samples()
        props = PropBoard.toggle(props, id: "lower")
        XCTAssertEqual(PropBoard.active(props).map(\.name), ["Lower third"])
        XCTAssertEqual(PropBoard.active(props).first?.kind, "text")
        props = PropBoard.toggle(props, id: "logo")
        XCTAssertEqual(PropBoard.active(props).map(\.kind), ["text", "image"])
        props = PropBoard.toggle(props, id: "lower")
        XCTAssertEqual(PropBoard.active(props).map(\.name), ["Logo"])
    }

    func testTimersCoverCountdownCountUpAndTimeOfDay() {
        let down = TimerDraft(name: "Sermon", mode: "countdown", seconds: 1200)
        XCTAssertEqual(down.mode, "countdown")
        XCTAssertEqual(down.sentence, "Sermon counts down 20 minutes.")
        XCTAssertEqual(down.overrunColor, "green")
        let up = TimerDraft(name: "Elapsed", mode: "count up", seconds: 0)
        XCTAssertEqual(up.mode, "elapsed")
        XCTAssertEqual(up.sentence, "Elapsed counts up.")
        var until = TimerDraft(name: "End", mode: "until", seconds: 0, until: "2026-12-06T18:00:00Z")
        XCTAssertEqual(until.mode, "until")
        XCTAssertEqual(until.requestBody()["until"] as? String, "2026-12-06T18:00:00Z")
        until.overrun = true
        XCTAssertEqual(until.overrunColor, "red")
    }
}
