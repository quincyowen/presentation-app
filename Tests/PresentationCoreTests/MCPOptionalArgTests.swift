import XCTest
@testable import PresentationCore

final class MCPOptionalArgTests: XCTestCase {
    func testInt() {
        XCTAssertEqual(MCPOptionalArg.int([:], "count", min: 1, max: 10, defaultValue: 3), .success(3))
        XCTAssertEqual(MCPOptionalArg.int(["count": .null], "count", min: 1, max: 10, defaultValue: 3), .success(3))
        XCTAssertEqual(MCPOptionalArg.int(["count": 7], "count", min: 1, max: 10, defaultValue: 3), .success(7))
        let bad: Result<Int, MCPToolError> = .failure(MCPToolError(message: "count must be a whole number from 1 to 10"))
        XCTAssertEqual(MCPOptionalArg.int(["count": 11], "count", min: 1, max: 10, defaultValue: 3), bad)
        XCTAssertEqual(MCPOptionalArg.int(["count": 2.5], "count", min: 1, max: 10, defaultValue: 3), bad)
        XCTAssertEqual(MCPOptionalArg.int(["count": "7"], "count", min: 1, max: 10, defaultValue: 3), bad)
    }

    func testBool() {
        XCTAssertEqual(MCPOptionalArg.bool([:], "loop", defaultValue: false), .success(false))
        XCTAssertEqual(MCPOptionalArg.bool(["loop": .null], "loop", defaultValue: true), .success(true))
        XCTAssertEqual(MCPOptionalArg.bool(["loop": true], "loop", defaultValue: false), .success(true))
        XCTAssertEqual(MCPOptionalArg.bool(["loop": "yes"], "loop", defaultValue: false), .failure(MCPToolError(message: "loop must be true or false")))
    }
}
