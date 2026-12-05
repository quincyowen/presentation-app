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

    func testLookIgnoresAudioAndUnknownNames() {
        XCTAssertEqual(LookEdit.layers(shown: ["audio", "nope", ""]), [])
        XCTAssertEqual(LookEdit.layers(shown: ["Lower third", "Messages"]).map(\.rawValue), ["lowerThird", "messages"])
    }

    func testLookKeepsStackOrder() {
        let layers = LookEdit.layers(shown: ["mask", "screenColor", "slide"])
        XCTAssertEqual(layers, [.screenColor, .slide, .mask])
    }

    func testARepeatedLayerIsListedOnce() {
        let layers = LookEdit.layers(shown: ["Slide", "slide", "SLIDE"])
        XCTAssertEqual(layers, [.slide])
        XCTAssertEqual(LookEdit.sentence(output: "Main", layers: layers), "Main shows Slide.")
    }

    func testASecondPropDoesNotTurnTheFirstOff() {
        var props = PropDraft.samples()
        props = PropBoard.toggle(props, id: "lower")
        props = PropBoard.toggle(props, id: "logo")
        XCTAssertEqual(props.map(\.enabled), [true, true])
        XCTAssertEqual(PropBoard.toggle(props, id: "missing").map(\.enabled), [true, true])
    }

    func testPropSamplesStartOff() {
        XCTAssertTrue(PropBoard.active(PropDraft.samples()).isEmpty)
        XCTAssertEqual(PropDraft.samples().map(\.kind), ["text", "image"])
    }

    func testTurningAPropOffKeepsItsWords() {
        var props = PropDraft.samples()
        props = PropBoard.toggle(props, id: "lower")
        props = PropBoard.toggle(props, id: "lower")
        XCTAssertEqual(props.first { $0.id == "lower" }?.enabled, false)
        XCTAssertEqual(props.first { $0.id == "lower" }?.text, "Welcome")
    }

    func testCountdownRequestUsesSeconds() {
        let body = TimerDraft(name: "Sermon", mode: "down", seconds: 90).requestBody()
        XCTAssertEqual(body["mode"] as? String, "countdown")
        XCTAssertEqual(body["seconds"] as? Int, 90)
        XCTAssertNil(body["until"])
    }

    func testUntilTimerCarriesTheClockTime() {
        let body = TimerDraft(name: "End", mode: "until", seconds: 0, until: "18:00").requestBody()
        XCTAssertEqual(body["mode"] as? String, "until")
        XCTAssertEqual(body["until"] as? String, "18:00")
    }

    func testACountUpLeavesTheClockOutOfTheRequest() {
        let timer = TimerDraft(name: "Elapsed", mode: "elapsed", seconds: 45)
        XCTAssertEqual(timer.sentence, "Elapsed counts up.")
        XCTAssertNil(timer.requestBody()["until"])
        XCTAssertEqual(timer.requestBody()["seconds"] as? Int, 45)
        XCTAssertEqual(timer.overrunColor, "green")
    }
}
