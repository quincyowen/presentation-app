import XCTest
@testable import PresentationCore

final class RemoteAuthTests: XCTestCase {
    func testGoodTokens() {
        XCTAssertEqual(RemoteAuth.header(token: "abc123"), "Bearer abc123")
        XCTAssertEqual(RemoteAuth.header(token: "  abc123\n"), "Bearer abc123")
    }

    func testBadTokensAreNil() {
        XCTAssertNil(RemoteAuth.header(token: ""))
        XCTAssertNil(RemoteAuth.header(token: "   "))
        XCTAssertNil(RemoteAuth.header(token: nil))
        XCTAssertNil(RemoteAuth.header(token: "abc 123"))
        XCTAssertNil(RemoteAuth.header(token: "abc\r\nX-Evil: 1"))
    }
}
