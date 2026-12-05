import XCTest
@testable import PresentationCore

final class VerseSplitterTests: XCTestCase {
    private let verses = [VerseText(number: 1, text: "In the beginning."), VerseText(number: 2, text: " And the earth. "), VerseText(number: 3, text: "Let there be light.")]

    func testPacksVersesUpToTheLimit() {
        XCTAssertEqual(VerseSplitter.slides(verses, maxChars: 40), ["1 In the beginning. 2 And the earth.", "3 Let there be light."])
        XCTAssertEqual(VerseSplitter.slides(verses, maxChars: 100), ["1 In the beginning. 2 And the earth. 3 Let there be light."])
    }

    func testLongVersesAndEmptyText() {
        XCTAssertEqual(VerseSplitter.slides(verses, maxChars: 10).count, 3)
        XCTAssertEqual(VerseSplitter.slides(verses, maxChars: 0), ["1 In the beginning.", "2 And the earth.", "3 Let there be light."])
        XCTAssertEqual(VerseSplitter.slides([VerseText(number: 4, text: "  "), VerseText(number: 5, text: "Amen")], maxChars: 40), ["5 Amen"])
        XCTAssertEqual(VerseSplitter.slides([], maxChars: 40), [])
    }
}
