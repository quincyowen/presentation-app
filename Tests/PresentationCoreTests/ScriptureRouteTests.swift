import XCTest
@testable import PresentationCore

final class ScriptureRouteTests: XCTestCase {
    func testLookupRoutesAcrossBundledTranslations() throws {
        let router = ControlRouter()
        let show = ScriptureShow()
        router.control = show
        let bibles = router.handle(method: "GET", path: "/v1/bibles", body: Data())
        let translations = ((bibles.json as? [String: Any])?["translations"] as? [[String: Any]])?.compactMap { $0["abbreviation"] as? String }
        XCTAssertEqual(translations, ["KJV", "WEB", "ASV"])

        let passages = ["Ps 23", "John 3:16-4:2", "Rom 8:28, 31"]
        var psalmOpenings: [String] = []
        for translation in ["KJV", "WEB", "ASV"] {
            for reference in passages {
                let body = Data(#"{"reference":"\#(reference)","translation":"\#(translation)","maxLines":2,"maxCharacters":0}"#.utf8)
                let response = router.handle(method: "POST", path: "/v1/scripture/lookup", body: body)
                XCTAssertEqual(response.status, 200, "\(translation) \(reference)")
                let json = try XCTUnwrap(response.json as? [String: Any])
                XCTAssertEqual(json["translation"] as? String, translation)
                let verses = try XCTUnwrap(json["verses"] as? [[String: Any]])
                XCTAssertFalse(verses.isEmpty)
                if reference == "Ps 23" {
                    XCTAssertEqual(verses.count, 6)
                    XCTAssertEqual(verses.first?["reference"] as? String, "Psalms 23:1")
                    psalmOpenings.append(verses.first?["text"] as? String ?? "")
                }
                if reference == "John 3:16-4:2" {
                    XCTAssertEqual(verses.count, 23)
                    XCTAssertEqual(verses.first?["reference"] as? String, "John 3:16")
                    XCTAssertEqual(verses.last?["reference"] as? String, "John 4:2")
                }
                if reference == "Rom 8:28, 31" {
                    XCTAssertEqual(verses.map { $0["verse"] as? Int }, [28, 31])
                }
            }
        }
        XCTAssertEqual(Set(psalmOpenings).count, 3)
        XCTAssertTrue(psalmOpenings[0].contains("shepherd"))
        XCTAssertTrue(psalmOpenings[1].contains("shepherd"))
        XCTAssertTrue(psalmOpenings[2].contains("shepherd"))
    }
}

private final class ScriptureShow: ShowControl {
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
    func apiBibles() -> [[String: Any]] { ScripturePassages.bibles() }
    func apiLookupScripture(reference: String, translation: String?, maxLines: Int?, maxCharacters: Int?) throws -> [String: Any] {
        try ScripturePassages.lookup(reference: reference, translation: translation ?? "KJV", maxLines: maxLines ?? 2, maxCharacters: maxCharacters ?? 0)
    }
}
