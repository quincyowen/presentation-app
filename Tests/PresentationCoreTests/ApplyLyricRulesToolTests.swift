import XCTest
@testable import PresentationCore

final class ApplyLyricRulesToolTests: XCTestCase {
    func testRulesFileRequest() {
        XCTAssertEqual(ApplyLyricRulesTool.requests(["rules_file": " /Users/me/rules.txt "]), .success([APIRequest(method: "POST", path: "/v1/build/lyric-rules", body: ["path": "/Users/me/rules.txt"])]))
        XCTAssertEqual(ApplyLyricRulesTool.requests(["rules_file": "rules.txt", "item": 3]), .success([APIRequest(method: "POST", path: "/v1/build/lyric-rules", body: ["path": "rules.txt", "item": 3])]))
    }

    func testBadArgumentsAreRejected() {
        XCTAssertEqual(ApplyLyricRulesTool.requests([:]), .failure(MCPToolError(message: "rules_file is required")))
        XCTAssertEqual(ApplyLyricRulesTool.requests(["rules_file": "../x.txt"]), .failure(MCPToolError(message: "rules_file must not contain '..'")))
        XCTAssertEqual(ApplyLyricRulesTool.requests(["rules_file": "a.txt", "item": -1]), .failure(MCPToolError(message: "item must be 0 or more")))
        XCTAssertEqual(ApplyLyricRulesTool.requests(["rules_file": "a.txt", "item": "two"]), .failure(MCPToolError(message: "item must be 0 or more")))
    }
}
