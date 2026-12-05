import XCTest
@testable import PresentationCore

final class BonjourEndpointTests: XCTestCase {
    func testPresentationServicesBecomeEndpoints() {
        let service = BonjourService(name: "Booth", host: "booth-mac.local.", port: 8742, txt: ["app": "presentation"])
        XCTAssertEqual(BonjourEndpoint.make(from: service, token: " abc "), RemoteEndpoint(host: "booth-mac.local", port: 8742, token: "abc"))
        XCTAssertEqual(BonjourEndpoint.make(from: service, token: nil), RemoteEndpoint(host: "booth-mac.local", port: 8742, token: nil))
        XCTAssertEqual(BonjourEndpoint.make(from: service, token: "  "), RemoteEndpoint(host: "booth-mac.local", port: 8742, token: nil))
    }

    func testOtherServicesAndBadAddressesAreNil() {
        XCTAssertNil(BonjourEndpoint.make(from: BonjourService(name: "P", host: "p.local.", port: 631, txt: ["app": "printer"]), token: nil))
        XCTAssertNil(BonjourEndpoint.make(from: BonjourService(name: "P", host: "p.local.", port: 631), token: nil))
        XCTAssertNil(BonjourEndpoint.make(from: BonjourService(name: "B", host: "", port: 8742, txt: ["app": "presentation"]), token: nil))
        XCTAssertNil(BonjourEndpoint.make(from: BonjourService(name: "B", host: "b.local.", port: 0, txt: ["app": "presentation"]), token: nil))
    }
}
