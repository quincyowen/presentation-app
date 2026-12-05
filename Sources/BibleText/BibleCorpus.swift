import Foundation

/// The bundled public-domain Bibles. Loaded once from zlib-compressed JSON resources.
public struct BibleCorpus: Sendable {
    public static let bundled: BibleCorpus = {
        do {
            return try BibleCorpus.loadBundled()
        } catch {
            fatalError("Bundled Bibles failed to load: \(error)")
        }
    }()

    public let info: [BibleTranslationInfo]
    private let translations: [StoredTranslation]

    public func translation(id raw: String) -> BibleTranslationInfo? {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return nil }
        return info.first { $0.id == key || $0.abbreviation.lowercased() == key }
    }

    public func lookup(_ raw: String, translation: String, maxLines: Int, maxCharacters: Int) throws -> ScriptureReading {
        guard let request = BibleReference.parse(raw) else {
            throw ScriptureError.unrecognized(raw.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        let stored = try storedTranslation(translation)
        let verses = try resolve(request, in: stored)
        let slides = ScriptureSlides.split(
            verses,
            maxLines: BibleReference.clampLines(maxLines),
            maxCharacters: BibleReference.clampCharacters(maxCharacters),
            translation: stored.abbreviation
        )
        return ScriptureReading(
            translationID: stored.id,
            translation: stored.abbreviation,
            reference: request.display,
            verses: verses,
            slides: slides
        )
    }

    public func search(_ query: String, translation: String, limit: Int) throws -> [ScriptureHit] {
        let stored = try storedTranslation(translation)
        let terms = SearchText.terms(query)
        guard !terms.isEmpty else { return [] }
        let cap = min(50, max(1, limit))
        let needles = terms.map { " \($0) " }
        var hits: [ScriptureHit] = []
        for record in stored.search {
            guard needles.allSatisfy({ record.folded.contains($0) }) else { continue }
            hits.append(ScriptureHit(
                translation: stored.abbreviation,
                book: record.book,
                chapter: record.chapter,
                verse: record.verse,
                text: record.text,
                reference: "\(record.book) \(record.chapter):\(record.verse)"
            ))
            if hits.count == cap { return hits }
        }
        return hits
    }

    public func verse(translation: String, book: String, chapter: Int, verse: Int) -> String? {
        guard let stored = try? storedTranslation(translation),
              let storedBook = stored.book(named: book),
              chapter >= 1, chapter <= storedBook.chapters.count else { return nil }
        let verses = storedBook.chapters[chapter - 1]
        guard verse >= 1, verse <= verses.count else { return nil }
        let text = verses[verse - 1]
        return text.isEmpty ? nil : text
    }

    private func storedTranslation(_ raw: String) throws -> StoredTranslation {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let stored = translations.first(where: { $0.id == key || $0.abbreviation.lowercased() == key }) else {
            throw ScriptureError.unknownTranslation(raw.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return stored
    }

    private func resolve(_ request: ScriptureRequest, in stored: StoredTranslation) throws -> [ResolvedVerse] {
        var verses: [ResolvedVerse] = []
        for span in request.spans {
            guard let book = stored.book(named: span.book) else {
                throw ScriptureError.noVerses(reference: request.display, translation: stored.name)
            }
            guard span.startChapter >= 1, span.endChapter <= book.chapters.count, span.startChapter <= span.endChapter else {
                throw ScriptureError.noVerses(reference: request.display, translation: stored.name)
            }
            if span.startChapter == span.endChapter {
                try append(book: book, chapter: span.startChapter, start: span.startVerse, end: span.endVerse, into: &verses, reference: request.display, translation: stored.name)
            } else {
                try append(book: book, chapter: span.startChapter, start: span.startVerse, end: nil, into: &verses, reference: request.display, translation: stored.name)
                if span.endChapter - span.startChapter > 1 {
                    for chapter in (span.startChapter + 1)..<span.endChapter {
                        try append(book: book, chapter: chapter, start: nil, end: nil, into: &verses, reference: request.display, translation: stored.name)
                    }
                }
                try append(book: book, chapter: span.endChapter, start: 1, end: span.endVerse, into: &verses, reference: request.display, translation: stored.name)
            }
        }
        if verses.isEmpty {
            throw ScriptureError.noVerses(reference: request.display, translation: stored.name)
        }
        return verses
    }

    private func append(book: StoredBook, chapter: Int, start: Int?, end: Int?, into verses: inout [ResolvedVerse], reference: String, translation: String) throws {
        let chapterVerses = book.chapters[chapter - 1]
        let first = start ?? 1
        let last = end ?? chapterVerses.count
        guard first >= 1, last <= chapterVerses.count, first <= last else {
            throw ScriptureError.noVerses(reference: reference, translation: translation)
        }
        for number in first...last {
            let text = chapterVerses[number - 1]
            guard !text.isEmpty else { continue }
            verses.append(ResolvedVerse(
                book: book.name,
                chapter: chapter,
                verse: number,
                text: text,
                versesInChapter: chapterVerses.count
            ))
        }
    }
}

extension BibleCorpus {
    static func loadBundled() throws -> BibleCorpus {
        let files = ["kjv", "web", "asv"]
        let stored = try files.map { try load(resource: $0) }
        let info = stored.map {
            BibleTranslationInfo(id: $0.id, name: $0.name, abbreviation: $0.abbreviation, verseCount: $0.verseCount)
        }
        return BibleCorpus(info: info, translations: stored)
    }

    private static func load(resource name: String) throws -> StoredTranslation {
        guard let url = Bundle.module.url(forResource: name, withExtension: "zlib", subdirectory: "Resources")
            ?? Bundle.module.url(forResource: name, withExtension: "zlib") else {
            throw ScriptureError.unreadable
        }
        let compressed = try Data(contentsOf: url)
        let json = try ZlibData.decompress(compressed)
        guard let object = try JSONSerialization.jsonObject(with: json) as? [String: Any],
              let id = object["id"] as? String,
              let title = object["name"] as? String,
              let abbreviation = object["abbreviation"] as? String,
              let books = object["books"] as? [[String: Any]] else {
            throw ScriptureError.unreadable
        }
        var storedBooks: [StoredBook] = []
        var count = 0
        for book in books {
            guard let name = book["n"] as? String, let chapters = book["c"] as? [[String]] else {
                throw ScriptureError.unreadable
            }
            count += chapters.reduce(0) { $0 + $1.reduce(0) { $0 + ($1.isEmpty ? 0 : 1) } }
            storedBooks.append(StoredBook(name: name, chapters: chapters))
        }
        guard storedBooks.count == 66, count > 30_000 else { throw ScriptureError.unreadable }
        var search: [SearchRecord] = []
        search.reserveCapacity(count)
        for book in storedBooks {
            for (chapterIndex, chapter) in book.chapters.enumerated() {
                for (verseIndex, text) in chapter.enumerated() where !text.isEmpty {
                    search.append(SearchRecord(
                        book: book.name,
                        chapter: chapterIndex + 1,
                        verse: verseIndex + 1,
                        text: text,
                        folded: SearchText.fold(text)
                    ))
                }
            }
        }
        return StoredTranslation(id: id, name: title, abbreviation: abbreviation, books: storedBooks, verseCount: count, search: search)
    }
}

enum SearchText {
    static func terms(_ query: String) -> [String] {
        fold(query).split(separator: " ").map(String.init).filter { $0.count >= 2 }
    }

    /// Lowercased text with punctuation turned into spaces, padded so matches fall on word boundaries.
    static func fold(_ text: String) -> String {
        var folded = " "
        var pendingSpace = false
        for byte in text.utf8 {
            let letter: UInt8?
            if byte >= 65 && byte <= 90 {
                letter = byte + 32
            } else if (byte >= 97 && byte <= 122) || (byte >= 48 && byte <= 57) {
                letter = byte
            } else {
                letter = nil
            }
            if let letter {
                if pendingSpace { folded.append(" ") }
                folded.append(Character(UnicodeScalar(letter)))
                pendingSpace = false
            } else {
                pendingSpace = !folded.hasSuffix(" ")
            }
        }
        if !folded.hasSuffix(" ") { folded.append(" ") }
        return folded
    }
}
