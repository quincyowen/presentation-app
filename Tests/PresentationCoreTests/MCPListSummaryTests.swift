import XCTest
@testable import PresentationCore

final class MCPListSummaryTests: XCTestCase {
    func testShortLists() {
        XCTAssertEqual(MCPListSummary.text(noun: "output", names: ["Main", " Stage ", ""], limit: 5), "2 outputs: Main, Stage")
        XCTAssertEqual(MCPListSummary.text(noun: "Look", names: ["Sunday"], limit: 5), "1 Look: Sunday")
        XCTAssertEqual(MCPListSummary.text(noun: "output", names: [], limit: 5), "No outputs")
    }

    func testLimit() {
        XCTAssertEqual(MCPListSummary.text(noun: "output", names: ["A", "B", "C", "D"], limit: 2), "4 outputs: A, B and 2 more")
        XCTAssertEqual(MCPListSummary.text(noun: "output", names: ["A", "B"], limit: 0), "2 outputs: A and 1 more")
    }
}
