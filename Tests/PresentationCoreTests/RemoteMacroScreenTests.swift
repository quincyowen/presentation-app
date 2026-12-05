import XCTest
@testable import PresentationCore

final class RemoteMacroScreenTests: XCTestCase {
    private let cues: JSONValue = ["cues": [["id": "blackout", "name": "Blackout", "detail": "All layers off"], ["id": "walkin", "name": "Walk in loop"], ["id": "lyrics", "name": "Lyrics only", "detail": "Clears media"]]]

    func testSearchFiltersTheGrid() {
        XCTAssertEqual(RemoteMacroScreen.make(cues: cues, filter: "", columns: 2).grid.map { $0.count }, [2, 1])
        XCTAssertEqual(RemoteMacroScreen.make(cues: cues, filter: " MEDIA ", columns: 2).grid.flatMap { $0 }.map { $0.id }, ["lyrics"])
        XCTAssertEqual(RemoteMacroScreen.make(cues: cues, filter: "loop", columns: 3).grid.flatMap { $0 }.map { $0.id }, ["walkin"])
        XCTAssertNil(RemoteMacroScreen.make(cues: cues, filter: "black", columns: 3).emptyText)
        guard let first = RemoteMacroScreen.make(cues: cues, filter: "", columns: 2).grid.first?.first else { return XCTFail("empty grid") }
        XCTAssertEqual(RemoteMacroScreen.fireRequest(for: first), RemoteMacroRequest.fire(id: "blackout"))
    }

    func testEmptyTexts() {
        XCTAssertEqual(RemoteMacroScreen.make(cues: cues, filter: " zzz ", columns: 2), RemoteMacroScreen(grid: [], emptyText: "No cues match \"zzz\""))
        XCTAssertEqual(RemoteMacroScreen.make(cues: nil, filter: "", columns: 2), RemoteMacroScreen(grid: [], emptyText: "No cues yet"))
    }
}
