import XCTest
@testable import PresentationCore

final class ChartParserTests: XCTestCase {
    func testStripsInlineChords() {
        let line = ChartParser.stripChords("[G]Amazing grace how [C]sweet the [G]sound")
        XCTAssertEqual(line, "Amazing grace how sweet the sound")
        XCTAssertFalse(line.contains("["))
    }

    func testSectionsAndReflowNeverShrink() {
        let sections = ChartParser.sections(from: SamplePlan.chart)
        XCTAssertEqual(sections.map(\.label), ["VERSE 1", "VERSE 2", "VERSE 3"])
        XCTAssertEqual(sections[0].lines.count, 4)
        let slides = ChartParser.reflow(sections[0].lines, perSlide: 2)
        XCTAssertEqual(slides.count, 2)
        XCTAssertEqual(slides[0].count, 2)
        XCTAssertEqual(slides[1].count, 2)
    }

    func testSequenceRepeatsVerse() {
        let plan = SamplePlan.make(linesPerSlide: 2)
        let song = plan.slides.filter { $0.itemType == .song }
        XCTAssertGreaterThanOrEqual(song.count, 8)
        XCTAssertEqual(song.filter { $0.sectionLabel == "VERSE 1" }.count, 4)
        XCTAssertTrue(plan.slides.contains { $0.itemType == .scripture && $0.reference == "John 1:1-5" })
        XCTAssertEqual(plan.organizationName, "Sample Congregation")
    }

    func testStraightAlphaUnpremultiply() {
        let (r, g, b) = ColorMath.unpremultiply(r: 0.5, g: 0.25, b: 0, a: 0.5)
        XCTAssertEqual(r, 1, accuracy: 0.001)
        XCTAssertEqual(g, 0.5, accuracy: 0.001)
        XCTAssertEqual(b, 0, accuracy: 0.001)
    }
}

final class PresetTests: XCTestCase {
    func testNamedPresetsMatchTheLayerStack() {
        let presets = PresetLibrary.builtIns()
        XCTAssertEqual(presets.map(\.name), ["Audience", "Lower third", "Full mix", "Lobby"])
        XCTAssertEqual(presets[1].visualLayers(), [.lowerThird])
        XCTAssertFalse(presets[0].layers.contains(.lowerThird))
        XCTAssertEqual(LayerKind.stackOrder, [.screenColor, .background, .liveInput, .slide, .announcements, .overlay, .lowerThird, .messages, .mask])
        XCTAssertFalse(LayerKind.audio.isVisual)
    }
}

final class ControlRouterTests: XCTestCase {
    func testNextAndClearRoutes() {
        let fake = FakeControl()
        let router = ControlRouter()
        router.control = fake
        let next = router.handle(method: "POST", path: "/v1/next", body: Data())
        XCTAssertEqual(next.status, 200)
        XCTAssertEqual(fake.nextCount, 1)
        let clear = router.handle(method: "POST", path: "/v1/layers/lowerThird/clear", body: Data())
        XCTAssertEqual(clear.status, 200)
        XCTAssertEqual(fake.cleared, ["lowerThird"])
        let missing = router.handle(method: "GET", path: "/v1/missing", body: Data())
        XCTAssertEqual(missing.status, 404)
    }
}

private final class FakeControl: ShowControl {
    var nextCount = 0
    var cleared: [String] = []
    func apiStatus() -> [String: Any] { [:] }
    func apiLive() -> [String: Any] { ["liveIndex": 1] }
    func apiNext() { nextCount += 1 }
    func apiPrevious() {}
    func apiGo(slide: Int) {}
    func apiClearLayer(_ name: String) { cleared.append(name) }
    func apiClearAll() {}
    func apiOutputs() -> [[String: Any]] { [] }
    func apiAddOutput(_ body: [String: Any]) throws -> [String: Any] { [:] }
    func apiRemoveOutput(_ id: UUID) {}
    func apiApplyPreset(output: UUID, name: String) throws {}
    func apiPresets() -> [[String: Any]] { [] }
    func apiSetTransition(layer: String, kind: String, duration: Double) {}
    func apiSources() -> [[String: Any]] { [] }
    func apiSetLiveInput(_ body: [String: Any]) throws {}
    func apiAudioPlay(fadeIn: Double, bed: Bool) {}
    func apiAudioStop(fadeOut: Double) {}
    func apiAudioDevices() -> [[String: Any]] { [] }
    func apiSetAudioDevice(_ id: UInt32) {}
    func apiSetText(layer: String, text: String) {}
    func apiSetMask(enabled: Bool, inset: Double) {}
    func apiSetColor(layer: String, color: RGBAColor) {}
    func apiFireCue(_ id: String) throws {}
    func apiPlugins() -> [[String: Any]] { [] }
    func apiShutdown() {}
}
