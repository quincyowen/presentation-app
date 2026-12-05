import XCTest
@testable import PresentationCore

final class RemoteURLsTests: XCTestCase {
    func testURLsAreBuilt() {
        XCTAssertEqual(RemoteURLs.url(endpoint: RemoteEndpoint(host: "192.168.1.20", port: 8742), path: "/v1/live")?.absoluteString, "http://192.168.1.20:8742/v1/live")
        XCTAssertEqual(RemoteURLs.url(endpoint: RemoteEndpoint(host: " mac.local ", port: 8742), path: "/v1/timers", query: ["name": "Walk in", "a": "1"])?.absoluteString, "http://mac.local:8742/v1/timers?a=1&name=Walk%20in")
    }

    func testBadEndpointsAreNil() {
        XCTAssertNil(RemoteURLs.url(endpoint: RemoteEndpoint(host: "", port: 8742), path: "/v1/live"))
        XCTAssertNil(RemoteURLs.url(endpoint: RemoteEndpoint(host: "a b", port: 8742), path: "/v1/live"))
        XCTAssertNil(RemoteURLs.url(endpoint: RemoteEndpoint(host: "mac.local", port: 0), path: "/v1/live"))
        XCTAssertNil(RemoteURLs.url(endpoint: RemoteEndpoint(host: "mac.local", port: 70000), path: "/v1/live"))
        XCTAssertNil(RemoteURLs.url(endpoint: RemoteEndpoint(host: "mac.local", port: 8742), path: "v1/live"))
    }
}
