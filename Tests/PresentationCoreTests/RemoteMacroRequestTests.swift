import XCTest
@testable import PresentationCore

final class RemoteMacroRequestTests: XCTestCase {
    func testGoodIDs() {
        XCTAssertEqual(RemoteMacroRequest.fire(id: "blackout"), APIRequest(method: "POST", path: "/v1/cues/blackout/fire"))
        XCTAssertEqual(RemoteMacroRequest.fire(id: " go-live_2 "), APIRequest(method: "POST", path: "/v1/cues/go-live_2/fire"))
    }

    func testUnsafeIDsAreNil() {
        XCTAssertNil(RemoteMacroRequest.fire(id: ""))
        XCTAssertNil(RemoteMacroRequest.fire(id: "a/b"))
        XCTAssertNil(RemoteMacroRequest.fire(id: ".."))
        XCTAssertNil(RemoteMacroRequest.fire(id: "black out"))
        XCTAssertNil(RemoteMacroRequest.fire(id: "café"))
    }
}
