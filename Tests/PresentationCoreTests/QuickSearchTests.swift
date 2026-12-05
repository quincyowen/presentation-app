import XCTest
@testable import PresentationCore

final class QuickSearchTests: XCTestCase {
    private let entries = [
        SearchEntry(id: "1", title: "Amazing Grace"), SearchEntry(id: "2", title: "Grace Alone"), SearchEntry(id: "3", title: "Your Grace Is Enough"),
        SearchEntry(id: "4", title: "Disgraceful"), SearchEntry(id: "5", title: "Gracefully Broken"), SearchEntry(id: "6", title: "Holy"),
    ]

    func testRanking() {
        XCTAssertEqual(QuickSearch.rank("grace", in: entries, limit: 10), ["2", "5", "1", "3", "4"])
        XCTAssertEqual(QuickSearch.rank(" Grace ", in: entries, limit: 2), ["2", "5"])
        XCTAssertEqual(QuickSearch.rank("HOLY", in: entries, limit: 5), ["6"])
    }

    func testEmptyQueriesLimitsAndTies() {
        XCTAssertEqual(QuickSearch.rank("  ", in: entries, limit: 5), [])
        XCTAssertEqual(QuickSearch.rank("grace", in: entries, limit: 0), [])
        XCTAssertEqual(QuickSearch.rank("zzz", in: entries, limit: 5), [])
        XCTAssertEqual(QuickSearch.rank("same", in: [SearchEntry(id: "b", title: "Same"), SearchEntry(id: "a", title: "Same")], limit: 5), ["a", "b"])
    }
}
