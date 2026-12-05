import XCTest
@testable import PresentationCore

final class RoundTwoTests: XCTestCase {
    func testLyricRulesRouteAndParser() {
        let rules = "lines_per_slide = 1\nstrip_chords = yes\n"
        let request = BuildLyricRulesTool.requests(["song": .string("Amazing Grace"), "rules": .string(rules)])
        guard case .success(let calls) = request else { return XCTFail("expected a request") }
        XCTAssertEqual(calls.first?.path, "/v1/build/lyric-rules")
        XCTAssertEqual(LyricRulesParser.parse(rules).linesPerSlide, 1)
        var song = DemoContent.amazingGrace
        song.lyricRules = rules
        var catalog = SongCatalog.empty()
        catalog.songs = [song]
        catalog.order = [ServiceOrderItem(id: "item", title: song.title, kind: "song", songID: song.id, lines: [])]
        let plan = CatalogPlan.make(from: catalog)
        XCTAssertTrue(plan.slides.allSatisfy { $0.lines.count == 1 })
        XCTAssertNil(BuildLyricRulesTool.requests([:]).value)
    }

    func testPlanningCenterImportStaysOffline() throws {
        let request = PlanningCenterImportTool.requests(["plan": .string("Sunday")])
        guard case .success(let calls) = request else { return XCTFail("expected a request") }
        XCTAssertEqual(calls.first?.path, "/v1/sources/planning-center/import")
        XCTAssertNil(PlanningCenterImportTool.requests([:]).value)
        let loaded = try PlanningCenterImport.load(body: ["plan": "Sunday"], linesPerSlide: 2, library: nil)
        XCTAssertEqual(loaded.plan.title, "Sunday")
        XCTAssertEqual(loaded.organizationName, "Planning Center")
        XCTAssertTrue(loaded.plan.slides.contains { $0.itemTitle == "Amazing Grace" })
        XCTAssertFalse(loaded.plan.slides.contains { $0.lines.joined().contains("[") })
    }

    func testOutputRouteAndLayersTools() {
        let id = "6F9619FF-8B86-D011-B42D-00C04FC964FF"
        let route = OutputRouteTool.requests(["output": .string(id), "receiver": .string(" tv-1 "), "name": .string("Lobby"), "resolution": .string("4k"), "frame_rate": .number(60)])
        guard case .success(let routes) = route else { return XCTFail("expected a route") }
        XCTAssertEqual(routes.first?.path, "/v1/outputs/\(id)/route")
        XCTAssertEqual(routes.first?.body?["resolution"]?.string, "4k")
        XCTAssertNil(OutputRouteTool.requests(["output": .string(id)]).value)
        let layers = OutputLayersTool.requests(["output": .string(id), "layers": .array([.string("slide"), .string("background")])])
        guard case .success(let layerCalls) = layers else { return XCTFail("expected layers") }
        XCTAssertEqual(layerCalls.first?.path, "/v1/outputs/\(id)/layers")
        XCTAssertNil(OutputLayersTool.requests(["output": .string(id), "layers": .array([.string("nope")])]).value)
    }

    func testRemoteClientDrivesControlServerInProcess() {
        let show = RemoteShow()
        let router = ControlRouter()
        router.control = show
        let server = ControlServer(router: router)
        let token = PairingToken.make(from: Array(repeating: 7, count: 32))
        var client = RemoteClient(endpoint: RemoteEndpoint(host: "127.0.0.1", port: 8742, token: token)) { url, method, body, authorization in
            XCTAssertEqual(authorization, "Bearer \(token ?? "")")
            XCTAssertEqual(url.host, "127.0.0.1")
            let response = server.router.handle(method: method, path: url.path, body: body ?? Data())
            let data = (try? JSONSerialization.data(withJSONObject: response.json)) ?? Data()
            return RemoteExchange(status: response.status, data: data)
        }
        let live = client.live()
        guard case .success(let liveJSON) = live else { return XCTFail("live failed") }
        XCTAssertEqual(liveJSON["service"]?.string, "Sunday Morning")
        XCTAssertEqual(client.state, .connected)
        _ = client.next()
        _ = client.back()
        _ = client.clear()
        XCTAssertEqual(show.events.filter { $0 != "live" }, ["next", "back", "clear"])
        XCTAssertEqual(show.events.first, "live")
        XCTAssertEqual(client.failures, 0)
        client.endpoint.token = "not-a-pairing-token"
        XCTAssertEqual(client.next(), .failure(.unauthorized))
    }

    func testBundledKJVAndGradientAndMutedVideo() {
        let slides = KJVSample.slides(reference: "John 3:16-18", linesPerSlide: 2)
        XCTAssertEqual(slides?.count, 2)
        XCTAssertTrue(slides?.first?.lines.joined().contains("For God so loved the world") == true)
        XCTAssertEqual(slides?.first?.itemType, .scripture)
        let mid = GradientFill.mix(top: RGBAColor(r: 0, g: 0, b: 0, a: 1), bottom: RGBAColor(r: 1, g: 1, b: 1, a: 1), t: 0.5)
        XCTAssertEqual(mid.r, 0.5, accuracy: 0.001)
        XCTAssertEqual(MediaBin.kind(for: "clip.mp4"), "video")
        XCTAssertTrue(MediaBin.videosAreMuted)
    }
}

private extension Result where Failure == MCPToolError {
    var value: Success? {
        if case .success(let value) = self { return value }
        return nil
    }
}

private final class RemoteShow: ShowControl {
    var events: [String] = []
    func apiStatus() -> [String: Any] { [:] }
    func apiLive() -> [String: Any] { events.append("live"); return ["service": "Sunday Morning", "liveIndex": 0] }
    func apiNext() { events.append("next") }
    func apiPrevious() { events.append("back") }
    func apiGo(slide: Int) {}
    func apiClearLayer(_ name: String) {}
    func apiClearAll() { events.append("clear") }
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
