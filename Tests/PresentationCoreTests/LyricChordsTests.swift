import XCTest
@testable import PresentationCore

final class LyricChordsTests: XCTestCase {
    func testChordsAreRemoved() {
        XCTAssertEqual(LyricChords.strip("[C]Amazing [F]grace"), "Amazing grace")
        XCTAssertEqual(LyricChords.strip("Hold [D/F#]me"), "Hold me")
        XCTAssertEqual(LyricChords.strip("Aw[G]esome"), "Awesome")
    }

    func testChordOnlyAndPlainLines() {
        XCTAssertEqual(LyricChords.strip("[C]   [G]"), "")
        XCTAssertEqual(LyricChords.strip("no chords here"), "no chords here")
        XCTAssertEqual(LyricChords.strip("a [b"), "a [b")
        XCTAssertEqual(LyricChords.strip(""), "")
    }
}
