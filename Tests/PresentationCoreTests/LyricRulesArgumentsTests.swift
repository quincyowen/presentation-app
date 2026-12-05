import XCTest
@testable import PresentationCore

final class LyricRulesArgumentsTests: XCTestCase {
    func testRulesFilePath() {
        XCTAssertEqual(LyricRulesArguments.path(" /Users/me/rules.txt "), .success("/Users/me/rules.txt"))
        XCTAssertEqual(LyricRulesArguments.path(nil), .failure(MCPToolError(message: "rules_file is required")))
        XCTAssertEqual(LyricRulesArguments.path("  "), .failure(MCPToolError(message: "rules_file is required")))
        XCTAssertEqual(LyricRulesArguments.path(3), .failure(MCPToolError(message: "rules_file is required")))
        XCTAssertEqual(LyricRulesArguments.path("../x.txt"), .failure(MCPToolError(message: "rules_file must not contain '..'")))
    }

    func testItemIndex() {
        XCTAssertEqual(LyricRulesArguments.item(nil), .success(nil))
        XCTAssertEqual(LyricRulesArguments.item(3), .success(3))
        XCTAssertEqual(LyricRulesArguments.item(0), .success(0))
        XCTAssertEqual(LyricRulesArguments.item(-1), .failure(MCPToolError(message: "item must be 0 or more")))
        XCTAssertEqual(LyricRulesArguments.item("two"), .failure(MCPToolError(message: "item must be 0 or more")))
        XCTAssertEqual(LyricRulesArguments.item(2.5), .failure(MCPToolError(message: "item must be 0 or more")))
    }
}
