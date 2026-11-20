import Foundation

public struct ScripturePassage: Equatable {
    public var book: String
    public var chapter: Int
    public var startVerse: Int
    public var endVerse: Int
    public var display: String {
        if startVerse == endVerse { return "\(book) \(chapter):\(startVerse)" }
        return "\(book) \(chapter):\(startVerse)-\(endVerse)"
    }
}

public enum ScriptureReferenceParser {
    public static func parse(_ raw: String) -> ScripturePassage? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ".", with: " ")
            .replacingOccurrences(of: ":", with: " ")
            .replacingOccurrences(of: ",", with: " ")
        let parts = cleaned.split(whereSeparator: \.isWhitespace).map(String.init)
        guard parts.count >= 2 else { return nil }
        var bookTokens: [String] = []
        var numbers: [String] = []
        for (index, part) in parts.enumerated() {
            let folded = part.lowercased()
            if index == 0, folded == "1" || folded == "2" || folded == "3" || folded == "i" || folded == "ii" || folded == "iii" {
                bookTokens.append(part)
                continue
            }
            if part.range(of: #"^\d"#, options: .regularExpression) != nil && !bookTokens.isEmpty {
                numbers.append(part)
            } else if numbers.isEmpty {
                bookTokens.append(part)
            } else {
                numbers.append(part)
            }
        }
        let book = canonicalBook(bookTokens.joined(separator: " "))
        guard let book else { return nil }
        let digits = numbers.joined(separator: " ").replacingOccurrences(of: "-", with: " ")
            .split(whereSeparator: \.isWhitespace).map(String.init)
        guard let chapter = Int(digits.first ?? "") else { return nil }
        let start = digits.count > 1 ? Int(digits[1]) ?? 1 : 1
        let end = digits.count > 2 ? Int(digits[2]) ?? start : start
        return ScripturePassage(book: book, chapter: chapter, startVerse: min(start, end), endVerse: max(start, end))
    }

    public static func canonicalBook(_ raw: String) -> String? {
        let key = raw.lowercased()
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: " ", with: "")
        return aliases[key]
    }

    private static let aliases: [String: String] = {
        var map: [String: String] = [:]
        let books: [(String, [String])] = [
            ("Genesis", ["genesis", "gen", "ge", "gn"]),
            ("Exodus", ["exodus", "exod", "exo", "ex"]),
            ("Leviticus", ["leviticus", "lev", "le", "lv"]),
            ("Numbers", ["numbers", "num", "nu", "nm"]),
            ("Deuteronomy", ["deuteronomy", "deut", "de", "dt"]),
            ("Joshua", ["joshua", "josh", "jos"]),
            ("Judges", ["judges", "judg", "jdg", "jg"]),
            ("Ruth", ["ruth", "ru", "rth"]),
            ("1 Samuel", ["1samuel", "1sam", "1sa", "isamuel", "isam"]),
            ("2 Samuel", ["2samuel", "2sam", "2sa", "iisamuel"]),
            ("1 Kings", ["1kings", "1king", "1ki", "1kgs"]),
            ("2 Kings", ["2kings", "2king", "2ki", "2kgs"]),
            ("1 Chronicles", ["1chronicles", "1chron", "1ch"]),
            ("2 Chronicles", ["2chronicles", "2chron", "2ch"]),
            ("Ezra", ["ezra", "ezr"]),
            ("Nehemiah", ["nehemiah", "neh", "ne"]),
            ("Esther", ["esther", "esth", "es"]),
            ("Job", ["job", "jb"]),
            ("Psalms", ["psalms", "psalm", "psa", "ps", "psm"]),
            ("Proverbs", ["proverbs", "prov", "pro", "pr"]),
            ("Ecclesiastes", ["ecclesiastes", "eccl", "ecc", "ec"]),
            ("Song of Solomon", ["songofsolomon", "song", "sos", "ss", "songofsongs"]),
            ("Isaiah", ["isaiah", "isa", "is"]),
            ("Jeremiah", ["jeremiah", "jer", "je"]),
            ("Lamentations", ["lamentations", "lam", "la"]),
            ("Ezekiel", ["ezekiel", "ezek", "eze"]),
            ("Daniel", ["daniel", "dan", "da"]),
            ("Hosea", ["hosea", "hos", "ho"]),
            ("Joel", ["joel", "joe", "jl"]),
            ("Amos", ["amos", "am"]),
            ("Obadiah", ["obadiah", "obad", "ob"]),
            ("Jonah", ["jonah", "jon", "jnh"]),
            ("Micah", ["micah", "mic", "mi"]),
            ("Nahum", ["nahum", "nah", "na"]),
            ("Habakkuk", ["habakkuk", "hab"]),
            ("Zephaniah", ["zephaniah", "zeph", "zep"]),
            ("Haggai", ["haggai", "hag"]),
            ("Zechariah", ["zechariah", "zech", "zec"]),
            ("Malachi", ["malachi", "mal"]),
            ("Matthew", ["matthew", "matt", "mat", "mt"]),
            ("Mark", ["mark", "mar", "mr", "mk"]),
            ("Luke", ["luke", "luk", "lu", "lk"]),
            ("John", ["john", "joh", "jn", "jhn"]),
            ("Acts", ["acts", "act", "ac"]),
            ("Romans", ["romans", "rom", "ro", "rm"]),
            ("1 Corinthians", ["1corinthians", "1cor", "1co"]),
            ("2 Corinthians", ["2corinthians", "2cor", "2co"]),
            ("Galatians", ["galatians", "gal", "ga"]),
            ("Ephesians", ["ephesians", "eph", "ep"]),
            ("Philippians", ["philippians", "phil", "php"]),
            ("Colossians", ["colossians", "col"]),
            ("1 Thessalonians", ["1thessalonians", "1thess", "1th"]),
            ("2 Thessalonians", ["2thessalonians", "2thess", "2th"]),
            ("1 Timothy", ["1timothy", "1tim", "1ti"]),
            ("2 Timothy", ["2timothy", "2tim", "2ti"]),
            ("Titus", ["titus", "tit"]),
            ("Philemon", ["philemon", "phm", "philem"]),
            ("Hebrews", ["hebrews", "heb"]),
            ("James", ["james", "jas", "jam"]),
            ("1 Peter", ["1peter", "1pet", "1pe"]),
            ("2 Peter", ["2peter", "2pet", "2pe"]),
            ("1 John", ["1john", "1jn"]),
            ("2 John", ["2john", "2jn"]),
            ("3 John", ["3john", "3jn"]),
            ("Jude", ["jude", "jud"]),
            ("Revelation", ["revelation", "rev", "re", "rv"]),
        ]
        for (name, keys) in books {
            map[name.lowercased().replacingOccurrences(of: " ", with: "")] = name
            for key in keys { map[key] = name }
        }
        return map
    }()
}

public struct BibleVerse: Codable, Equatable {
    public var book: String
    public var chapter: Int
    public var verse: Int
    public var text: String
}

public struct BibleTranslation: Codable, Equatable {
    public var id: String
    public var name: String
    public var abbreviation: String
    public var sourceFormat: String
    public var verses: [BibleVerse]
}

public enum BibleLibrary {
    public static func slides(passage: ScripturePassage, bible: BibleTranslation, linesPerSlide: Int, itemID: UUID = UUID(), itemIndex: Int = 0) -> [PlanSlide] {
        let verses = bible.verses.filter {
            $0.book.compare(passage.book, options: .caseInsensitive) == .orderedSame
                && $0.chapter == passage.chapter
                && $0.verse >= passage.startVerse
                && $0.verse <= passage.endVerse
        }.sorted { $0.verse < $1.verse }
        let lines = verses.map { "\($0.verse) \($0.text)" }
        let groups = ChartParser.reflow(lines.isEmpty ? ["\(passage.display) is not in the imported \(bible.abbreviation)."] : lines, perSlide: max(1, linesPerSlide))
        return groups.map { group in
            PlanSlide(id: UUID(), itemID: itemID, itemTitle: passage.display, itemType: .scripture, sectionLabel: "Scripture", lines: group, reference: "\(passage.display) \(bible.abbreviation)", itemIndex: itemIndex)
        }
    }

    public static func importXML(data: Data, into library: LibraryLayout) throws -> BibleTranslation {
        guard data.count <= 80_000_000 else { throw BibleImportError.unreadable }
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw BibleImportError.unreadable
        }
        let translation: BibleTranslation
        if text.contains("<XMLBIBLE") || text.contains("<BIBLEBOOK") {
            translation = try ZefaniaImporter.parse(text)
        } else if text.contains("osis") || text.contains("osisID") {
            translation = try OSISImporter.parse(text)
        } else {
            throw BibleImportError.unknownFormat
        }
        try library.prepare()
        try AtomicFile.write(translation, to: library.biblesDirectory.appendingPathComponent("\(translation.id).json"))
        return translation
    }

    public static func loadAll(library: LibraryLayout) -> [BibleTranslation] {
        let files = (try? FileManager.default.contentsOfDirectory(at: library.biblesDirectory, includingPropertiesForKeys: nil)) ?? []
        return files.compactMap { url in
            guard url.pathExtension == "json" else { return nil }
            return try? JSONDecoder().decode(BibleTranslation.self, from: Data(contentsOf: url))
        }.sorted { $0.abbreviation < $1.abbreviation }
    }
}

public enum BibleImportError: LocalizedError {
    case unreadable
    case unknownFormat
    public var errorDescription: String? {
        switch self {
        case .unreadable: return "That Bible file could not be read as text."
        case .unknownFormat: return "Import a Zefania XML or OSIS XML file. This app does not ship Bible text."
        }
    }
}

enum ZefaniaImporter {
    static func parse(_ xml: String) throws -> BibleTranslation {
        let parser = XMLSlice(xml)
        let name = parser.attribute("biblename", in: "XMLBIBLE") ?? parser.attribute("biblename", in: "bible") ?? "Imported Bible"
        var verses: [BibleVerse] = []
        let books = parser.elements("BIBLEBOOK")
        for book in books {
            let bookName = ScriptureReferenceParser.canonicalBook(book.attribute("bname") ?? "") ?? (book.attribute("bname") ?? "Book")
            for chapter in book.elements("CHAPTER") {
                guard let chapterNumber = Int(chapter.attribute("cnumber") ?? "") else { continue }
                for verse in chapter.elements("VERS") {
                    guard let number = Int(verse.attribute("vnumber") ?? "") else { continue }
                    let text = verse.innerText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty {
                        verses.append(BibleVerse(book: bookName, chapter: chapterNumber, verse: number, text: text))
                    }
                }
            }
        }
        guard !verses.isEmpty else { throw BibleImportError.unknownFormat }
        let abbreviation = name.split(separator: " ").compactMap { $0.first }.map(String.init).joined().uppercased()
        return BibleTranslation(id: slug(name), name: name, abbreviation: abbreviation.isEmpty ? "BIBLE" : abbreviation, sourceFormat: "zefania", verses: verses)
    }
}

enum OSISImporter {
    static func parse(_ xml: String) throws -> BibleTranslation {
        let parser = XMLSlice(xml)
        let name = parser.attribute("osisIDWork", in: "work") ?? parser.attribute("xml:lang", in: "osisText").map { _ in "OSIS Bible" } ?? "OSIS Bible"
        var verses: [BibleVerse] = []
        for verse in parser.elements("verse") {
            guard let osisID = verse.attribute("osisID") else { continue }
            let pieces = osisID.split(separator: ".").map(String.init)
            guard pieces.count >= 3, let chapter = Int(pieces[pieces.count - 2]), let number = Int(pieces.last ?? "") else { continue }
            let bookToken = pieces.dropLast(2).joined(separator: " ")
            let book = ScriptureReferenceParser.canonicalBook(bookToken) ?? bookToken
            let text = verse.innerText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                verses.append(BibleVerse(book: book, chapter: chapter, verse: number, text: text))
            }
        }
        guard !verses.isEmpty else { throw BibleImportError.unknownFormat }
        return BibleTranslation(id: slug(name), name: name, abbreviation: "OSIS", sourceFormat: "osis", verses: verses)
    }
}

private func slug(_ name: String) -> String {
    let cleaned = name.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == " " }
    let joined = String(String.UnicodeScalarView(cleaned)).replacingOccurrences(of: " ", with: "-")
    return joined.isEmpty ? UUID().uuidString : joined
}

/// A small XML reader for the two Bible formats. It is not a general XML library.
struct XMLSlice {
    let xml: String
    init(_ xml: String) { self.xml = xml }

    func attribute(_ name: String, in element: String) -> String? {
        guard let range = xml.range(of: "<\(element)", options: .caseInsensitive) else { return nil }
        let tail = xml[range.lowerBound...]
        guard let end = tail.range(of: ">") else { return nil }
        let header = String(tail[..<end.upperBound])
        return XMLSlice.attribute(name, in: header)
    }

    func elements(_ name: String) -> [XMLSlice] {
        var found: [XMLSlice] = []
        var search = xml.startIndex
        let open = "<\(name)"
        while let range = xml.range(of: open, options: .caseInsensitive, range: search..<xml.endIndex) {
            guard let start = xml.range(of: ">", range: range.lowerBound..<xml.endIndex) else { break }
            if xml[xml.index(before: start.lowerBound)] == "/" {
                found.append(XMLSlice(String(xml[range.lowerBound..<start.upperBound])))
                search = start.upperBound
                continue
            }
            let close = "</\(name)>"
            guard let end = xml.range(of: close, options: .caseInsensitive, range: start.upperBound..<xml.endIndex) else { break }
            found.append(XMLSlice(String(xml[range.lowerBound..<end.upperBound])))
            search = end.upperBound
        }
        return found
    }

    var innerText: String {
        guard let start = xml.range(of: ">") else { return "" }
        let body = xml[start.upperBound...]
        guard let end = body.range(of: "</", options: .caseInsensitive) else { return "" }
        return XMLSlice.decode(String(body[..<end.lowerBound]).replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression))
    }

    func attribute(_ name: String) -> String? {
        XMLSlice.attribute(name, in: xml)
    }

    private static func attribute(_ name: String, in header: String) -> String? {
        let pattern = "\(name)\\s*=\\s*\"([^\"]*)\""
        guard let match = header.range(of: pattern, options: [.regularExpression, .caseInsensitive]) else { return nil }
        let chunk = String(header[match])
        guard let quote = chunk.range(of: "\"") else { return nil }
        return decode(String(chunk[quote.upperBound...].dropLast()))
    }

    private static func decode(_ text: String) -> String {
        text.replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
    }
}
