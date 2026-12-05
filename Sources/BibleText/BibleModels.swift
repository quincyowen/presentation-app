import Foundation

public enum ScriptureError: LocalizedError, Equatable {
    case unrecognized(String)
    case unknownTranslation(String)
    case noVerses(reference: String, translation: String)
    case unreadable

    public var errorDescription: String? {
        switch self {
        case .unrecognized(let raw):
            return "Could not read “\(raw)”. Try something like Jn 3:16-18, Ps 23, or Rom 8:28, 31."
        case .unknownTranslation(let name):
            return "Unknown translation “\(name)”. Use KJV, WEB, or ASV."
        case .noVerses(let reference, let translation):
            return "\(reference) is not in the \(translation)."
        case .unreadable:
            return "The bundled Bible text could not be read."
        }
    }
}

public struct BibleTranslationInfo: Equatable, Sendable {
    public var id: String
    public var name: String
    public var abbreviation: String
    public var verseCount: Int

    public init(id: String, name: String, abbreviation: String, verseCount: Int) {
        self.id = id
        self.name = name
        self.abbreviation = abbreviation
        self.verseCount = verseCount
    }
}

/// One verse after a reference has been resolved against a translation.
public struct ResolvedVerse: Equatable, Sendable {
    public var book: String
    public var chapter: Int
    public var verse: Int
    public var text: String
    /// How many verse slots the chapter has, including numbers a translation leaves blank.
    public var versesInChapter: Int

    public init(book: String, chapter: Int, verse: Int, text: String, versesInChapter: Int) {
        self.book = book
        self.chapter = chapter
        self.verse = verse
        self.text = text
        self.versesInChapter = versesInChapter
    }

    public var reference: String { "\(book) \(chapter):\(verse)" }
}

/// A continuous run of verses. A missing verse number means the whole chapter.
public struct VerseSpan: Equatable, Sendable {
    public var book: String
    public var startChapter: Int
    public var startVerse: Int?
    public var endChapter: Int
    public var endVerse: Int?

    public init(book: String, startChapter: Int, startVerse: Int?, endChapter: Int, endVerse: Int?) {
        self.book = book
        self.startChapter = startChapter
        self.startVerse = startVerse
        self.endChapter = endChapter
        self.endVerse = endVerse
    }
}

public struct ScriptureRequest: Equatable, Sendable {
    public var spans: [VerseSpan]
    public var display: String

    public init(spans: [VerseSpan], display: String) {
        self.spans = spans
        self.display = display
    }
}

public struct ScriptureSlideText: Equatable, Sendable {
    public var lines: [String]
    public var footer: String

    public init(lines: [String], footer: String) {
        self.lines = lines
        self.footer = footer
    }
}

public struct ScriptureReading: Equatable, Sendable {
    public var translationID: String
    public var translation: String
    public var reference: String
    public var verses: [ResolvedVerse]
    public var slides: [ScriptureSlideText]

    public init(translationID: String, translation: String, reference: String, verses: [ResolvedVerse], slides: [ScriptureSlideText]) {
        self.translationID = translationID
        self.translation = translation
        self.reference = reference
        self.verses = verses
        self.slides = slides
    }
}

public struct ScriptureHit: Equatable, Sendable {
    public var translation: String
    public var book: String
    public var chapter: Int
    public var verse: Int
    public var text: String
    public var reference: String

    public init(translation: String, book: String, chapter: Int, verse: Int, text: String, reference: String) {
        self.translation = translation
        self.book = book
        self.chapter = chapter
        self.verse = verse
        self.text = text
        self.reference = reference
    }
}

struct StoredBook: Sendable {
    var name: String
    var chapters: [[String]]
}

struct SearchRecord: Sendable {
    var book: String
    var chapter: Int
    var verse: Int
    var text: String
    var folded: String
}

struct StoredTranslation: Sendable {
    var id: String
    var name: String
    var abbreviation: String
    var books: [StoredBook]
    var verseCount: Int
    var search: [SearchRecord]

    func book(named name: String) -> StoredBook? {
        books.first { $0.name.compare(name, options: .caseInsensitive) == .orderedSame }
    }
}
