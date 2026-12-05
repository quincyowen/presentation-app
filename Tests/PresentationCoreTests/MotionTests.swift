import XCTest
@testable import PresentationCore

final class MotionTests: XCTestCase {
    func testCatalogStoresMotionPerSongItemAndService() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = root.appendingPathComponent("catalog.json")
        defer { try? FileManager.default.removeItem(at: root) }
        var catalog = DemoContent.catalog()
        catalog.motionDefault = MotionLibrary.info("linen").choice(speed: 0.5)
        catalog.songs[0].motion = MotionLibrary.info("aurora").choice(speed: 1.2)
        catalog.order[1].motion = MotionLibrary.info("embers").choice()
        try SongCatalogStore.save(catalog, to: url)
        let loaded = try SongCatalogStore.load(from: url)
        XCTAssertEqual(loaded.motionDefault?.look, "linen")
        XCTAssertEqual(loaded.songs[0].motion?.look, "aurora")
        XCTAssertEqual(loaded.songs[0].motion?.speed ?? 0, 1.2, accuracy: 0.001)
        XCTAssertEqual(loaded.order[1].motion?.look, "embers")
        XCTAssertNil(loaded.order[0].motion)
    }

    func testSelectionPrefersItemThenSongThenService() {
        var catalog = SongCatalog.empty()
        catalog.motionDefault = MotionLibrary.info("waves").choice()
        catalog.songs = [CatalogSong(id: "song", title: "Grace", author: "", lyrics: "Verse 1\nLine", motion: MotionLibrary.info("aurora").choice())]
        catalog.order = [
            ServiceOrderItem(id: "welcome", title: "Welcome", kind: "welcome", songID: nil, lines: ["Hi"]),
            ServiceOrderItem(id: "grace", title: "Grace", kind: "song", songID: "song", lines: [], motion: MotionLibrary.info("bokeh").choice()),
        ]
        XCTAssertEqual(MotionResolver.current(catalog: catalog, itemIndex: 0).look, "waves")
        XCTAssertEqual(MotionResolver.current(catalog: catalog, itemIndex: 1).look, "bokeh")
        catalog.order[1].motion = nil
        XCTAssertEqual(MotionResolver.current(catalog: catalog, itemIndex: 1).look, "aurora")
        catalog.songs[0].motion = nil
        XCTAssertEqual(MotionResolver.current(catalog: catalog, itemIndex: 1).look, "waves")
        catalog.motionDefault = nil
        XCTAssertEqual(MotionResolver.current(catalog: catalog, itemIndex: nil).look, "drift")
        XCTAssertTrue(MotionResolver.apply(choice: nil, scope: "song", id: "Grace", catalog: &catalog))
        XCTAssertFalse(MotionResolver.apply(choice: MotionLibrary.defaultChoice, scope: "item", id: "missing", catalog: &catalog))
        XCTAssertEqual(MotionLibrary.looks.count, 8)
        XCTAssertEqual(MotionCrossfade.mix(elapsed: 0.35), 0.5, accuracy: 0.001)
        XCTAssertEqual(MotionChoice(look: "nope", primary: .black, secondary: .white, speed: 9).clamped().look, "drift")
        XCTAssertEqual(MotionChoice(look: "rays", primary: .black, secondary: .white, speed: 9).clamped().speed, 2, accuracy: 0.001)
    }

    func testMotionAPIListsAndSets() {
        let list = MotionTool.listRequest()
        XCTAssertEqual(list.method, "GET")
        XCTAssertEqual(list.path, "/v1/motion")
        guard case .success(let set) = MotionTool.setRequest(["scope": .string("song"), "id": .string("amazing-grace"), "look": .string("Aurora"), "speed": .number(0.4)]) else {
            return XCTFail("expected a set request")
        }
        XCTAssertEqual(set.path, "/v1/motion")
        XCTAssertEqual(set.body?["look"]?.string, "aurora")
        XCTAssertEqual(set.body?["speed"]?.double ?? 0, 0.4, accuracy: 0.001)
        XCTAssertNil(MotionTool.setRequest(["scope": .string("item")]).value)
        let router = ControlRouter()
        let show = MotionShow()
        router.control = show
        let body = try? JSONSerialization.data(withJSONObject: ["scope": "service", "look": "embers", "speed": 1])
        let response = router.handle(method: "POST", path: "/v1/motion", body: body ?? Data())
        XCTAssertEqual(response.status, 200)
        XCTAssertEqual(show.setLook, "embers")
        let listed = router.handle(method: "GET", path: "/v1/motion", body: Data())
        XCTAssertEqual(listed.status, 200)
        let unavailable = ControlRouter()
        let bare = MotionUnavailable()
        unavailable.control = bare
        XCTAssertEqual(unavailable.handle(method: "POST", path: "/v1/motion", body: Data("{}".utf8)).status, 400)
    }
}

private extension Result where Failure == MCPToolError {
    var value: Success? {
        if case .success(let value) = self { return value }
        return nil
    }
}

private final class MotionShow: ShowControl {
    var setLook = ""
    func apiStatus() -> [String: Any] { [:] }
    func apiLive() -> [String: Any] { [:] }
    func apiNext() {}
    func apiPrevious() {}
    func apiGo(slide: Int) {}
    func apiClearLayer(_ name: String) {}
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
    func apiMotion() -> [String: Any] { ["looks": MotionLibrary.listJSON()] }
    func apiSetMotion(_ body: [String: Any]) throws -> [String: Any] {
        setLook = body["look"] as? String ?? ""
        return ["ok": true]
    }
}

private final class MotionUnavailable: ShowControl {
    func apiStatus() -> [String: Any] { [:] }
    func apiLive() -> [String: Any] { [:] }
    func apiNext() {}
    func apiPrevious() {}
    func apiGo(slide: Int) {}
    func apiClearLayer(_ name: String) {}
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
