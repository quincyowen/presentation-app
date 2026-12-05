import XCTest
@testable import PresentationCore

final class RemotePlanTests: XCTestCase {
    func testPlanPayloadKeepsOrderAndSlides() {
        let plan = SamplePlan.make(linesPerSlide: 2)
        let items = RemotePlanPayload.items(from: plan.slides)
        XCTAssertEqual(items.map(\.title), ["Amazing Grace", "John 1:1-5"])
        XCTAssertEqual(items.map(\.kind), ["song", "scripture"])
        let slides = RemotePlanPayload.slides(from: plan.slides)
        XCTAssertEqual(slides.first?.index, 0)
        XCTAssertEqual(slides.first?.section.isEmpty, false)
        XCTAssertGreaterThan(slides.count, 4)
        let json = RemotePlanPayload.json(service: plan.title, organization: plan.organizationName, slides: plan.slides)
        XCTAssertEqual(json["service"] as? String, "Sample service")
        XCTAssertEqual((json["items"] as? [[String: Any]])?.count, 2)
    }

    func testPairingLinkRoundTripAndRouter() {
        var bytes = [UInt8](repeating: 0, count: 32)
        for index in bytes.indices { bytes[index] = UInt8(index + 1) }
        let token = PairingToken.make(from: bytes) ?? ""
        let link = RemotePairingLink.link(host: "192.168.1.20", port: 8742, token: token)
        let parsed = link.flatMap { RemotePairingLink.parse($0) }
        XCTAssertEqual(parsed, RemoteEndpoint(host: "192.168.1.20", port: 8742, token: token))
        XCTAssertEqual(RemotePairingLink.code(from: token), PairingCode.make(from: bytes))
        XCTAssertEqual(PairingCode.display(PairingCode.make(from: bytes)).contains(" "), true)
        XCTAssertNil(RemotePairingLink.parse("https://example.com"))
        XCTAssertNil(RemotePairingLink.link(host: "bad host", port: 8742, token: token))

        let router = ControlRouter()
        let show = PlanShow()
        router.control = show
        let plan = router.handle(method: "GET", path: "/v1/plan", body: Data())
        XCTAssertEqual(plan.status, 200)
        XCTAssertEqual((plan.json as? [String: Any])?["service"] as? String, "Sunday Morning")
        let pairing = router.handle(method: "GET", path: "/v1/pairing", body: Data())
        XCTAssertEqual(pairing.status, 200)
        XCTAssertEqual(((pairing.json as? [String: Any])?["code"] as? String)?.count, 6)
    }
}

private final class PlanShow: ShowControl {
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
    func apiPlan() -> [String: Any] { ["service": "Sunday Morning", "items": [], "slides": []] }
    func apiPairing() -> [String: Any] { ["code": "123456", "display": "123 456", "token": "ab"] }
}
