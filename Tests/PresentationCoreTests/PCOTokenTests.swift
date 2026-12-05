import XCTest
@testable import PresentationCore

final class PCOTokenTests: XCTestCase {
    func testParse() {
        XCTAssertEqual(PCOTokenPolicy.parse(["access_token": "a1", "refresh_token": "r1", "expires_in": 7200, "created_at": 1000], now: 5000), PCOToken(accessToken: "a1", refreshToken: "r1", expiresAt: 8200))
        XCTAssertEqual(PCOTokenPolicy.parse(["access_token": " a1 ", "refresh_token": "r1", "expires_in": 7200], now: 5000)?.expiresAt, 12200)
        XCTAssertNil(PCOTokenPolicy.parse(["access_token": "a1", "expires_in": 7200], now: 0))
        XCTAssertNil(PCOTokenPolicy.parse(["access_token": "a1", "refresh_token": "r1", "expires_in": 0], now: 0))
        XCTAssertNil(PCOTokenPolicy.parse(["access_token": "a1", "refresh_token": "r1", "expires_in": "7200"], now: 0))
        XCTAssertNil(PCOTokenPolicy.parse(nil, now: 0))
    }

    func testNeedsRefresh() {
        let token = PCOToken(accessToken: "a", refreshToken: "r", expiresAt: 8200)
        XCTAssertFalse(PCOTokenPolicy.needsRefresh(token, now: 7800, margin: 300))
        XCTAssertTrue(PCOTokenPolicy.needsRefresh(token, now: 7900, margin: 300))
        XCTAssertTrue(PCOTokenPolicy.needsRefresh(nil, now: 0, margin: 300))
    }
}
