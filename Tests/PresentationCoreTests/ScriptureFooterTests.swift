import XCTest
@testable import PresentationCore

final class ScriptureFooterTests: XCTestCase {
    func testReferences() {
        XCTAssertEqual(ScriptureFooter.text(book: "John", chapter: 3, verseStart: 16, verseEnd: 18, translation: "WEB"), "John 3:16–18 (WEB)")
        XCTAssertEqual(ScriptureFooter.text(book: " John ", chapter: 3, verseStart: 16, verseEnd: 16, translation: ""), "John 3:16")
        XCTAssertEqual(ScriptureFooter.text(book: "John", chapter: 3, verseStart: 16, verseEnd: 10, translation: " KJV "), "John 3:16 (KJV)")
    }

    func testWholeChapterAndEmpty() {
        XCTAssertEqual(ScriptureFooter.text(book: "Psalm", chapter: 23, verseStart: 0, verseEnd: 0, translation: "BSB"), "Psalm 23 (BSB)")
        XCTAssertEqual(ScriptureFooter.text(book: "Amen", chapter: 0, verseStart: 5, verseEnd: 6, translation: "WEB"), "Amen (WEB)")
        XCTAssertEqual(ScriptureFooter.text(book: "  ", chapter: 1, verseStart: 1, verseEnd: 1, translation: "WEB"), "")
    }
}
