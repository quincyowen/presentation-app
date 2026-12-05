import XCTest
@testable import PresentationCore

final class RemoteSongRowsTests: XCTestCase {
    private let json: JSONValue = ["songs": [
        ["id": "s2", "title": "how great thou art", "linesPerSlide": 4],
        ["id": " s1 ", "title": " Amazing Grace ", "linesPerSlide": 1],
        ["id": "s3", "title": ""],
        ["id": "s1", "title": "Copy", "linesPerSlide": 2],
        ["id": "", "title": "No id"],
    ]]

    func testRowsAreCleanedAndSorted() {
        XCTAssertEqual(RemoteSongRows.rows(from: json, search: ""), [
            RemoteSongRow(id: "s1", title: "Amazing Grace", detail: "1 line per slide"),
            RemoteSongRow(id: "s2", title: "how great thou art", detail: "4 lines per slide"),
            RemoteSongRow(id: "s3", title: "Untitled", detail: ""),
        ])
    }

    func testSearchAndEmptyAnswers() {
        XCTAssertEqual(RemoteSongRows.rows(from: json, search: " GRACE ").map { $0.id }, ["s1"])
        XCTAssertEqual(RemoteSongRows.rows(from: json, search: "t").map { $0.id }, ["s2", "s3"])
        XCTAssertEqual(RemoteSongRows.rows(from: nil, search: ""), [])
        XCTAssertEqual(RemoteSongRows.rows(from: ["songs": "nope"], search: ""), [])
    }
}
