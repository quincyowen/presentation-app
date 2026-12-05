import XCTest
@testable import PresentationCore

final class LyricWrapTests: XCTestCase {
    func testLongLinesAreWrapped() {
        XCTAssertEqual(LyricWrap.wrap("Amazing grace how sweet the sound", maxLength: 16), ["Amazing grace", "how sweet the", "sound"])
        XCTAssertEqual(LyricWrap.wrap("Supercalifragilistic word", maxLength: 5), ["Supercalifragilistic", "word"])
    }

    func testNoWrapAndBlankLines() {
        XCTAssertEqual(LyricWrap.wrap("Amazing grace", maxLength: 0), ["Amazing grace"])
        XCTAssertEqual(LyricWrap.wrap("   ", maxLength: 10), [])
        XCTAssertEqual(LyricWrap.wrap("  a   b  ", maxLength: 10), ["a b"])
    }
}
