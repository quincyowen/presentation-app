import XCTest
@testable import PresentationCore

final class MCPRequiredArgTests: XCTestCase {
    func testTrimmedValue() {
        XCTAssertEqual(MCPRequiredArg.string(["name": " Stage "], "name"), .success("Stage"))
        XCTAssertEqual(MCPRequiredArg.string(["name": "Lobby", "x": 1], "name"), .success("Lobby"))
    }

    func testMissingOrBlank() {
        XCTAssertEqual(MCPRequiredArg.string([:], "name"), .failure(MCPToolError(message: "name is required")))
        XCTAssertEqual(MCPRequiredArg.string(["name": 3], "name"), .failure(MCPToolError(message: "name is required")))
        XCTAssertEqual(MCPRequiredArg.string(["title": "  "], "title"), .failure(MCPToolError(message: "title is required")))
    }
}
