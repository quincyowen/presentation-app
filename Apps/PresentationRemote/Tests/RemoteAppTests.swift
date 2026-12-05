import XCTest
@testable import PresentationRemote

final class RemoteAppTests: XCTestCase {
    @MainActor
    func testStandaloneStepsThroughTheDemo() {
        let session = RemoteSession(transport: StubTransport())
        session.openStandalone()
        XCTAssertEqual(session.mode, .standalone)
        XCTAssertEqual(session.slides.count, 6)
        XCTAssertEqual(session.items.map(\.title), ["Welcome", "Amazing Grace", "Holy, Holy, Holy"])
        session.next()
        XCTAssertEqual(session.liveIndex, 1)
        XCTAssertEqual(session.summary.position, "2 of 6")
        session.go(to: 99)
        XCTAssertEqual(session.liveIndex, 5)
        session.back()
        XCTAssertEqual(session.liveIndex, 4)
        XCTAssertEqual(SlideStrip.rows(count: session.slides.filter { $0.item == 1 }.count, compact: true).flatMap { $0 }.count, 3)
    }

    func testCommandsMatchTheControlAPI() {
        XCTAssertEqual(RemoteCommands.clearWords().map(\.path), ["/v1/layers/slide/clear", "/v1/layers/lowerThird/clear"])
        XCTAssertEqual(RemoteCommands.clearBackground().path, "/v1/layers/background/clear")
        XCTAssertEqual(RemoteCommands.logo().path, "/v1/clear-to-logo")
        XCTAssertEqual(RemoteCommands.look("Lobby").body?["name"]?.string, "Lobby")
        XCTAssertEqual(RemoteCommands.stage("Walk on").body?["text"]?.string, "Walk on")
        XCTAssertEqual(RemoteCommands.motion("aurora").body?["look"]?.string, "aurora")
        XCTAssertEqual(RemoteMacroRequest.fire(id: "clear-lyrics")?.path, "/v1/cues/clear-lyrics/fire")
        XCTAssertEqual(RemoteTimerRequests.quickStart(name: "Sermon", minutes: 20)?.path, "/v1/timers")
        XCTAssertEqual(SectionColorName.tone("Chorus"), "chorus")
        XCTAssertEqual(SectionColorName.tone("Bridge"), "bridge")
        XCTAssertEqual(SectionColorName.tone("Verse 1"), "verse")
    }

    @MainActor
    func testDiscoveryFillsTheBoothAddress() {
        let session = RemoteSession(transport: StubTransport())
        let service = BoothAnnouncement.service(name: "Presentation", host: "booth.local.", port: 8742)
        session.noteDiscovery(service)
        XCTAssertEqual(session.host, "booth.local")
        XCTAssertEqual(session.portText, "8742")
        XCTAssertEqual(session.status, "Found Presentation")
    }

    @MainActor
    func testScannedQRFillsThePairingLink() {
        let session = RemoteSession(transport: StubTransport())
        var bytes = [UInt8](repeating: 6, count: 32)
        bytes[0] = 9
        let token = PairingToken.make(from: bytes) ?? ""
        let link = RemotePairingLink.link(host: "192.168.1.20", port: 8742, token: token) ?? ""
        XCTAssertTrue(session.acceptQR(link))
        XCTAssertEqual(session.host, "192.168.1.20")
        XCTAssertEqual(session.portText, "8742")
        XCTAssertTrue(session.paired)
        XCTAssertFalse(session.acceptQR("not a code"))
    }

    func testPairingLinkRoundTrip() {
        var bytes = [UInt8](repeating: 7, count: 32)
        bytes[0] = 1
        let token = PairingToken.make(from: bytes) ?? ""
        let link = RemotePairingLink.link(host: "10.0.0.8", port: 8742, token: token)
        XCTAssertEqual(RemotePairingLink.parse(link ?? "")?.host, "10.0.0.8")
        XCTAssertEqual(RemotePairingLink.code(from: token).count, 6)
        XCTAssertNil(RemotePairingLink.parse("not a link"))
    }
}

private struct StubTransport: RemoteTransport {
    func send(url: URL, method: String, body: Data?, authorization: String?) -> RemoteExchange {
        RemoteExchange(status: 200, data: Data("{}".utf8))
    }
}
