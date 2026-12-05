import XCTest
@testable import BibleText

final class BibleReferenceTests: XCTestCase {
    func testAbbreviationsAndSingleChapterRanges() {
        let john = BibleReference.parse("Jn 3:16")
        XCTAssertEqual(john?.display, "John 3:16")
        XCTAssertEqual(john?.spans.first?.book, "John")
        XCTAssertEqual(john?.spans.first?.startChapter, 3)
        XCTAssertEqual(john?.spans.first?.startVerse, 16)
        XCTAssertEqual(john?.spans.first?.endVerse, 16)

        let loose = BibleReference.parse("jn 3 16-18")
        XCTAssertEqual(loose?.display, "John 3:16-18")
        XCTAssertEqual(loose?.spans.first?.startVerse, 16)
        XCTAssertEqual(loose?.spans.first?.endVerse, 18)

        let corinthians = BibleReference.parse("1 Cor 13:4-7")
        XCTAssertEqual(corinthians?.display, "1 Corinthians 13:4-7")
        XCTAssertEqual(BibleReference.parse("1Cor. 13:4")?.spans.first?.book, "1 Corinthians")
        XCTAssertEqual(BibleReference.parse("II Cor 5:17")?.display, "2 Corinthians 5:17")
        XCTAssertEqual(BibleReference.parse("3 Jn 4")?.display, "3 John 4")
        XCTAssertEqual(BibleReference.canonicalName("Song of Solomon"), "Song of Solomon")
    }

    func testWholeChaptersCrossChapterRangesAndLists() {
        let psalm = BibleReference.parse("Ps 23")
        XCTAssertEqual(psalm?.display, "Psalms 23")
        XCTAssertNil(psalm?.spans.first?.startVerse)
        XCTAssertNil(psalm?.spans.first?.endVerse)
        XCTAssertEqual(BibleReference.parse("Psalm 23")?.spans.first?.book, "Psalms")
        XCTAssertEqual(BibleReference.parse("John 3")?.display, "John 3")

        let across = BibleReference.parse("John 3:16-4:2")
        XCTAssertEqual(across?.display, "John 3:16-4:2")
        XCTAssertEqual(across?.spans.first?.startChapter, 3)
        XCTAssertEqual(across?.spans.first?.startVerse, 16)
        XCTAssertEqual(across?.spans.first?.endChapter, 4)
        XCTAssertEqual(across?.spans.first?.endVerse, 2)

        let list = BibleReference.parse("Rom 8:28, 31")
        XCTAssertEqual(list?.display, "Romans 8:28, 31")
        XCTAssertEqual(list?.spans.count, 2)
        XCTAssertEqual(list?.spans.map(\.startVerse), [28, 31])
        XCTAssertEqual(BibleReference.parse("Romans 8:28, 31-32")?.display, "Romans 8:28, 31-32")
        XCTAssertEqual(BibleReference.parse("John 3:16; Romans 8:28")?.display, "John 3:16; Romans 8:28")
    }

    func testParserRejectsTextThatIsNotAReference() {
        XCTAssertNil(BibleReference.parse(""))
        XCTAssertNil(BibleReference.parse("John"))
        XCTAssertNil(BibleReference.parse("not a book 3:16"))
        XCTAssertNil(BibleReference.parse("John 3:16 please"))
    }
}

final class BibleCorpusTests: XCTestCase {
    func testJohn316InEachTranslation() {
        let kjv = BibleCorpus.bundled.verse(translation: "KJV", book: "John", chapter: 3, verse: 16)
        let web = BibleCorpus.bundled.verse(translation: "WEB", book: "John", chapter: 3, verse: 16)
        let asv = BibleCorpus.bundled.verse(translation: "ASV", book: "John", chapter: 3, verse: 16)
        XCTAssertEqual(kjv, "For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life.")
        XCTAssertEqual(web, "For God so loved the world, that he gave his only born Son, that whoever believes in him should not perish, but have eternal life.")
        XCTAssertEqual(asv, "For God so loved the world, that he gave his only begotten Son, that whosoever believeth on him should not perish, but have eternal life.")
        XCTAssertEqual(BibleCorpus.bundled.info.map(\.verseCount), [31102, 31098, 31086])
    }

    func testPackedTranslationsStayUnderFifteenMegabytes() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/BibleText/Resources")
        let files = try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.fileSizeKey])
        let bytes = try files.reduce(0) { total, url in
            total + (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
        }
        XCTAssertGreaterThan(bytes, 1_000_000)
        XCTAssertLessThan(bytes, 15_000_000)
    }

    func testLookupRangesListsAndMissingVerses() throws {
        let psalm = try BibleCorpus.bundled.lookup("Ps 23", translation: "KJV", maxLines: 2, maxCharacters: 0)
        XCTAssertEqual(psalm.verses.count, 6)
        XCTAssertEqual(psalm.verses.first?.text, "The LORD is my shepherd; I shall not want.")

        let across = try BibleCorpus.bundled.lookup("John 3:16-4:2", translation: "KJV", maxLines: 4, maxCharacters: 0)
        XCTAssertEqual(across.verses.count, 23)
        XCTAssertEqual(across.verses.first?.reference, "John 3:16")
        XCTAssertEqual(across.verses.last?.reference, "John 4:2")

        let list = try BibleCorpus.bundled.lookup("Rom 8:28, 31", translation: "KJV", maxLines: 2, maxCharacters: 0)
        XCTAssertEqual(list.verses.map(\.verse), [28, 31])
        XCTAssertTrue(list.verses[0].text.contains("all things work together"))
        XCTAssertEqual(list.slides.first?.footer, "Romans 8:28, 31 KJV")

        XCTAssertThrowsError(try BibleCorpus.bundled.lookup("Acts 8:37", translation: "WEB", maxLines: 2, maxCharacters: 0))
    }

    func testSearchStaysInsideOneTranslation() throws {
        let kjv = try BibleCorpus.bundled.search("still waters", translation: "KJV", limit: 10)
        XCTAssertTrue(kjv.contains { $0.reference == "Psalms 23:2" })
        XCTAssertTrue(kjv.allSatisfy { $0.translation == "KJV" })

        let web = try BibleCorpus.bundled.search("only born", translation: "web", limit: 20)
        XCTAssertTrue(web.contains { $0.reference == "John 3:16" })
        let kjvBorn = try BibleCorpus.bundled.search("only born", translation: "KJV", limit: 20)
        XCTAssertFalse(kjvBorn.contains { $0.reference == "John 3:16" })

        let none = try BibleCorpus.bundled.search("xyzzyplugh", translation: "ASV", limit: 5)
        XCTAssertTrue(none.isEmpty)
        XCTAssertThrowsError(try BibleCorpus.bundled.search("grace", translation: "NIV", limit: 5))
    }
}

final class ScriptureSlideTests: XCTestCase {
    func testLineCapKeepsVerseNumbersAndReferenceFooter() throws {
        let reading = try BibleCorpus.bundled.lookup("John 3:16-18", translation: "KJV", maxLines: 2, maxCharacters: 0)
        XCTAssertEqual(reading.slides.count, 2)
        XCTAssertEqual(reading.slides[0].lines.count, 2)
        XCTAssertTrue(reading.slides[0].lines[0].hasPrefix("16 "))
        XCTAssertTrue(reading.slides[0].lines[1].hasPrefix("17 "))
        XCTAssertEqual(reading.slides[0].footer, "John 3:16-17 KJV")
        XCTAssertTrue(reading.slides[1].lines[0].hasPrefix("18 "))
        XCTAssertEqual(reading.slides[1].footer, "John 3:18 KJV")
        XCTAssertTrue(reading.slides[0].lines[0].contains("For God so loved the world"))
    }

    func testCharacterCapWrapsAVerseWithoutLosingWords() throws {
        let text = try XCTUnwrap(BibleCorpus.bundled.verse(translation: "KJV", book: "John", chapter: 3, verse: 16))
        let reading = try BibleCorpus.bundled.lookup("John 3:16", translation: "KJV", maxLines: 2, maxCharacters: 40)
        let lines = reading.slides.flatMap(\.lines)
        XCTAssertGreaterThan(lines.count, 1)
        XCTAssertTrue(lines.allSatisfy { $0.hasPrefix("16 ") })
        for line in lines {
            let words = line.split(separator: " ")
            let singleWord = words.count <= 2
            XCTAssertTrue(line.count <= 40 || singleWord)
        }
        let rebuilt = lines.map { line -> String in
            var words = line.split(separator: " ").map(String.init)
            if words.first == "16" { words.removeFirst() }
            return words.joined(separator: " ")
        }.joined(separator: " ")
        XCTAssertEqual(rebuilt, text)
        XCTAssertTrue(reading.slides.allSatisfy { $0.footer.contains("John 3:16") && $0.footer.hasSuffix("KJV") })
    }
}
