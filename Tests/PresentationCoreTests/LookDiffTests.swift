import XCTest
@testable import PresentationCore

final class LookDiffTests: XCTestCase {
    func testChanges() {
        let current = ["Stage": "Lyrics", "Stream": "LT", "Lobby": "Off"]
        let look = ["Stage": "Lyrics", "Stream": "Clean", "Aux": "Lyrics"]
        XCTAssertEqual(LookDiff.changes(current: current, look: look), ["Aux: set to Lyrics", "Stream: LT -> Clean"])
    }

    func testNothingToDo() {
        XCTAssertEqual(LookDiff.changes(current: ["A": "x"], look: [:]), [])
        XCTAssertEqual(LookDiff.changes(current: ["A": "x", "B": "y"], look: ["A": "x", "B": "y"]), [])
        XCTAssertEqual(LookDiff.changes(current: [:], look: ["B": "y"]), ["B: set to y"])
    }
}
