import XCTest
@testable import PresentationCore

final class RemoteGateTests: XCTestCase {
    func testLocalhostAndMCPStayOpen() {
        let token = PairingToken.make(from: Array(repeating: 4, count: 32)) ?? ""
        XCTAssertNil(RemoteGate.denial(host: "127.0.0.1", authorization: nil, token: token))
        XCTAssertNil(RemoteGate.denial(host: "localhost", authorization: nil, token: token))
        XCTAssertNil(RemoteGate.denial(host: "::1", authorization: nil, token: token))
        XCTAssertEqual(RemoteGate.kind(host: "127.0.0.1"), .local)
    }

    func testRemoteWithoutATokenIsRejected() {
        let token = PairingToken.make(from: Array(repeating: 4, count: 32)) ?? ""
        XCTAssertEqual(
            RemoteGate.denial(host: "10.0.0.8", authorization: nil, token: token),
            "Pair with the booth before calling the control API."
        )
        XCTAssertNotNil(RemoteGate.denial(host: "10.0.0.8", authorization: "Bearer not-a-token", token: token))
        let other = PairingToken.make(from: Array(repeating: 9, count: 32)) ?? ""
        XCTAssertNotNil(RemoteGate.denial(host: "10.0.0.8", authorization: "Bearer \(other)", token: token))
    }

    func testRemoteWithTheCurrentTokenIsAllowed() {
        let token = PairingToken.make(from: Array(repeating: 4, count: 32)) ?? ""
        XCTAssertNil(RemoteGate.denial(host: "10.0.0.8", authorization: "Bearer \(token)", token: token))
        XCTAssertEqual(RemoteGate.bearer("bearer \(token)"), token)
        XCTAssertNil(RemoteGate.bearer("Token \(token)"))
        XCTAssertNotNil(RemoteGate.denial(host: "10.1.1.1", authorization: "Bearer", token: token))
    }

    func testRouterReturns401AndRotationReplacesTheToken() {
        let router = ControlRouter()
        let show = TokenShow()
        router.control = show
        let denied = router.handle(method: "GET", path: "/v1/live", body: Data(), clientHost: "192.168.1.20", authorization: nil)
        XCTAssertEqual(denied.status, 401)
        XCTAssertEqual((denied.json as? [String: Any])?["error"] as? String, "Pair with the booth before calling the control API.")
        XCTAssertEqual(denied.extraHeaders["WWW-Authenticate"], "Bearer")

        let open = router.handle(method: "GET", path: "/v1/live", body: Data(), clientHost: "127.0.0.1", authorization: nil)
        XCTAssertEqual(open.status, 200)

        let first = show.token
        let allowed = router.handle(method: "POST", path: "/v1/next", body: Data(), clientHost: "192.168.1.20", authorization: "Bearer \(first)")
        XCTAssertEqual(allowed.status, 200)
        XCTAssertEqual(show.events, ["next"])

        let rotated = router.handle(method: "POST", path: "/v1/pairing/rotate", body: Data(), clientHost: "127.0.0.1", authorization: nil)
        XCTAssertEqual(rotated.status, 200)
        let next = (rotated.json as? [String: Any])?["token"] as? String ?? ""
        XCTAssertNotEqual(next, first)
        XCTAssertEqual((rotated.json as? [String: Any])?["rotated"] as? Bool, true)
        XCTAssertEqual(router.handle(method: "POST", path: "/v1/next", body: Data(), clientHost: "192.168.1.20", authorization: "Bearer \(first)").status, 401)
        XCTAssertEqual(router.handle(method: "POST", path: "/v1/next", body: Data(), clientHost: "192.168.1.20", authorization: "Bearer \(next)").status, 200)
    }
}

private final class TokenShow: ShowControl {
    var token = PairingToken.make(from: Array(repeating: 3, count: 32)) ?? ""
    var events: [String] = []

    func apiStatus() -> [String: Any] { [:] }
    func apiLive() -> [String: Any] { ["service": "Sunday"] }
    func apiNext() { events.append("next") }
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
    func apiPairingToken() -> String { token }
    func apiRotatePairing() -> [String: Any] {
        token = PairingToken.make(from: Array(repeating: 8, count: 32)) ?? ""
        return ["token": token, "code": "111111", "display": "111 111", "rotated": true]
    }
}
