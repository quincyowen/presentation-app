import XCTest
@testable import PresentationCore

final class RemoteMacroRowsTests: XCTestCase {
    func testCuesBecomeButtons() {
        let json: JSONValue = ["cues": [["id": "blackout", "name": " Blackout ", "detail": "Clears all layers"], ["id": "logo"]]]
        XCTAssertEqual(RemoteMacroRows.rows(from: json), [
            RemoteMacroRow(id: "blackout", title: "Blackout", detail: "Clears all layers"),
            RemoteMacroRow(id: "logo", title: "logo", detail: ""),
        ])
    }

    func testEntriesWithoutAnIDAreSkipped() {
        XCTAssertEqual(RemoteMacroRows.rows(from: ["cues": [["name": "No id"], ["id": " "]]]), [])
        XCTAssertEqual(RemoteMacroRows.rows(from: nil), [])
        XCTAssertEqual(RemoteMacroRows.rows(from: ["cues": 5]), [])
    }
}
