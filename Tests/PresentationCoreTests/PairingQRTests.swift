import XCTest
@testable import PresentationCore

final class PairingQRTests: XCTestCase {
    func testChoosesAReachableAddress() {
        XCTAssertEqual(LanAddress.choose(["127.0.0.1", "192.168.1.20"]), "192.168.1.20")
        XCTAssertEqual(LanAddress.choose(["127.0.0.1"]), "127.0.0.1")
        XCTAssertFalse(LanAddress.current().isEmpty)
    }

    func testBlankAndLoopbackAddressesFallBackToLocalhost() {
        XCTAssertEqual(LanAddress.choose([]), "127.0.0.1")
        XCTAssertEqual(LanAddress.choose(["0.0.0.0", "  ", "127.0.0.2"]), "127.0.0.1")
    }

    func testAShortTokenDoesNotBecomeAPairingLink() {
        XCTAssertNil(RemotePairingLink.link(host: "192.168.1.20", port: 8742, token: "abc"))
        XCTAssertNil(RemotePairingLink.parse("presentation://192.168.1.20:8742?token=abc"))
        XCTAssertEqual(RemotePairingLink.code(from: "abc"), "")
    }

    func testTheSixDigitCodeComesFromTheToken() throws {
        let token = try XCTUnwrap(PairingToken.make(from: Array(repeating: 6, count: 32)))
        let code = RemotePairingLink.code(from: token)
        XCTAssertEqual(code.count, 6)
        XCTAssertTrue(code.allSatisfy(\.isNumber))
    }

    #if canImport(CoreImage)
    func testQRRoundTripsThePairingLink() throws {
        let token = try XCTUnwrap(PairingToken.make(from: Array(repeating: 6, count: 32)))
        let link = try XCTUnwrap(RemotePairingLink.link(host: "192.168.1.20", port: 8742, token: token))
        let png = try XCTUnwrap(PairingQR.png(for: link))
        XCTAssertGreaterThan(png.count, 100)
        XCTAssertEqual(PairingQR.read(png), link)
        XCTAssertEqual(RemotePairingLink.parse(PairingQR.read(png) ?? "")?.host, "192.168.1.20")
        XCTAssertNil(PairingQR.png(for: ""))
    }
    #endif
}
