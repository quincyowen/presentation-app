import XCTest
@testable import PresentationCore

final class MCPErrorTextTests: XCTestCase {
    func testProblems() {
        XCTAssertEqual(MCPErrorText.fromProblems([]), "OK")
        XCTAssertEqual(MCPErrorText.fromProblems(["  "]), "OK")
        XCTAssertEqual(MCPErrorText.fromProblems([" Name is required "]), "Error: Name is required")
        XCTAssertEqual(MCPErrorText.fromProblems(["A", "", "B"]), "2 problems:\n- A\n- B")
    }

    func testStatus() {
        XCTAssertEqual(MCPErrorText.fromStatus(204, message: ""), "OK")
        XCTAssertEqual(MCPErrorText.fromStatus(403, message: "x"), "Not allowed: pair this device again")
        XCTAssertEqual(MCPErrorText.fromStatus(404, message: ""), "Not found")
        XCTAssertEqual(MCPErrorText.fromStatus(404, message: " no cue "), "Not found: no cue")
        XCTAssertEqual(MCPErrorText.fromStatus(500, message: "boom"), "The app had a problem (500): boom")
        XCTAssertEqual(MCPErrorText.fromStatus(418, message: ""), "Request failed (418)")
        XCTAssertEqual(MCPErrorText.fromStatus(429, message: "slow"), "Too many requests: wait a moment")
    }
}
