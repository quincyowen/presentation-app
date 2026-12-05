import XCTest
@testable import PresentationCore

final class LyricRulesRequestTests: XCTestCase {
    func testRequestWithoutItem() {
        XCTAssertEqual(LyricRulesRequest.make(path: "rules.txt", item: nil), APIRequest(method: "POST", path: "/v1/build/lyric-rules", body: ["path": "rules.txt"]))
        XCTAssertNil(LyricRulesRequest.make(path: "/Users/me/rules.txt", item: nil).body?["item"])
    }

    func testRequestWithItem() {
        XCTAssertEqual(LyricRulesRequest.make(path: "a.txt", item: 3), APIRequest(method: "POST", path: "/v1/build/lyric-rules", body: ["path": "a.txt", "item": 3]))
        XCTAssertEqual(LyricRulesRequest.make(path: "a.txt", item: 0).body?["item"]?.int, 0)
    }
}
