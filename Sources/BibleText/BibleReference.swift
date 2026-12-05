import Foundation

/// Turns operator text such as "Jn 3:16-4:2" or "Rom 8:28, 31" into verse spans.
public enum BibleReference {
    public static func parse(_ raw: String) -> ScriptureRequest? {
        let prepared = prepare(raw)
        guard !prepared.isEmpty else { return nil }
        var parser = Parser(text: prepared)
        guard let spans = parser.parseAll(), parser.finished, !spans.isEmpty else { return nil }
        let normalized = spans.map(normalize)
        return ScriptureRequest(spans: normalized, display: display(normalized))
    }

    /// A book name or abbreviation, with no chapter. "1 cor" and "Song of Solomon" both resolve.
    public static func canonicalName(_ raw: String) -> String? {
        let key = compact(raw)
        guard !key.isEmpty else { return nil }
        return aliases[key]
    }

    public static func clampLines(_ value: Int) -> Int {
        min(16, max(1, value))
    }

    public static func clampCharacters(_ value: Int) -> Int {
        min(500, max(0, value))
    }

    private static func prepare(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
    }

    private static func compact(_ raw: String) -> String {
        raw.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    private static func normalize(_ span: VerseSpan) -> VerseSpan {
        let startVerse = span.startVerse
        let endVerse = span.endVerse
        let reversedChapter = span.endChapter < span.startChapter
        let reversedVerse = span.startChapter == span.endChapter
            && (endVerse ?? Int.max) < (startVerse ?? 1)
        guard reversedChapter || reversedVerse else { return span }
        return VerseSpan(
            book: span.book,
            startChapter: span.endChapter,
            startVerse: endVerse,
            endChapter: span.startChapter,
            endVerse: startVerse
        )
    }

    private static func display(_ spans: [VerseSpan]) -> String {
        var parts: [String] = []
        var index = 0
        while index < spans.count {
            let book = spans[index].book
            var group: [VerseSpan] = []
            while index < spans.count, spans[index].book == book {
                group.append(spans[index])
                index += 1
            }
            parts.append(display(group: group))
        }
        return parts.joined(separator: "; ")
    }

    private static func display(group: [VerseSpan]) -> String {
        guard let first = group.first else { return "" }
        if group.count == 1 {
            return display(span: first)
        }
        let sameChapter = group.allSatisfy {
            $0.startChapter == first.startChapter
                && $0.endChapter == first.startChapter
                && $0.startVerse != nil
        }
        if sameChapter {
            let bits = group.map { span -> String in
                let start = span.startVerse ?? 1
                let end = span.endVerse ?? start
                return start == end ? "\(start)" : "\(start)-\(end)"
            }
            return "\(first.book) \(first.startChapter):\(bits.joined(separator: ", "))"
        }
        return group.map(display(span:)).joined(separator: "; ")
    }

    private static func display(span: VerseSpan) -> String {
        if span.startVerse == nil, span.endVerse == nil {
            if span.startChapter == span.endChapter {
                return "\(span.book) \(span.startChapter)"
            }
            return "\(span.book) \(span.startChapter)-\(span.endChapter)"
        }
        let start = span.startVerse ?? 1
        if span.startChapter == span.endChapter {
            guard let end = span.endVerse else { return "\(span.book) \(span.startChapter)" }
            if start == end { return "\(span.book) \(span.startChapter):\(start)" }
            return "\(span.book) \(span.startChapter):\(start)-\(end)"
        }
        let end = span.endVerse ?? 1
        return "\(span.book) \(span.startChapter):\(start)-\(span.endChapter):\(end)"
    }

    private static let numberWords: [String: String] = [
        "i": "1", "ii": "2", "iii": "3",
        "1st": "1", "2nd": "2", "3rd": "3",
        "first": "1", "second": "2", "third": "3",
    ]

    private static let aliases: [String: String] = {
        var map: [String: String] = [:]
        let books: [(String, [String])] = [
            ("Genesis", ["genesis", "gen", "ge", "gn"]),
            ("Exodus", ["exodus", "exod", "exo", "ex"]),
            ("Leviticus", ["leviticus", "lev", "le", "lv"]),
            ("Numbers", ["numbers", "num", "nu", "nm", "nb"]),
            ("Deuteronomy", ["deuteronomy", "deut", "deu", "dt"]),
            ("Joshua", ["joshua", "josh", "jos"]),
            ("Judges", ["judges", "judg", "jdg", "jg"]),
            ("Ruth", ["ruth", "ru", "rth"]),
            ("1 Samuel", ["1samuel", "1sam", "1sa", "1sm"]),
            ("2 Samuel", ["2samuel", "2sam", "2sa", "2sm"]),
            ("1 Kings", ["1kings", "1king", "1ki", "1kgs"]),
            ("2 Kings", ["2kings", "2king", "2ki", "2kgs"]),
            ("1 Chronicles", ["1chronicles", "1chron", "1chr", "1ch"]),
            ("2 Chronicles", ["2chronicles", "2chron", "2chr", "2ch"]),
            ("Ezra", ["ezra", "ezr"]),
            ("Nehemiah", ["nehemiah", "neh", "ne"]),
            ("Esther", ["esther", "esth", "est", "es"]),
            ("Job", ["job", "jb"]),
            ("Psalms", ["psalms", "psalm", "psa", "psm", "ps", "pss"]),
            ("Proverbs", ["proverbs", "proverb", "prov", "pro", "prv", "pr"]),
            ("Ecclesiastes", ["ecclesiastes", "eccles", "eccl", "ecc", "ec"]),
            ("Song of Solomon", ["songofsolomon", "songofsongs", "songofsong", "canticles", "canticle", "song", "sos", "ss"]),
            ("Isaiah", ["isaiah", "isa", "is"]),
            ("Jeremiah", ["jeremiah", "jer", "je"]),
            ("Lamentations", ["lamentations", "lam", "la"]),
            ("Ezekiel", ["ezekiel", "ezek", "eze"]),
            ("Daniel", ["daniel", "dan", "da"]),
            ("Hosea", ["hosea", "hos", "ho"]),
            ("Joel", ["joel", "joe", "jl"]),
            ("Amos", ["amos", "am"]),
            ("Obadiah", ["obadiah", "obad", "oba", "ob"]),
            ("Jonah", ["jonah", "jnh", "jon"]),
            ("Micah", ["micah", "mic", "mi"]),
            ("Nahum", ["nahum", "nah", "na"]),
            ("Habakkuk", ["habakkuk", "hab"]),
            ("Zephaniah", ["zephaniah", "zeph", "zep"]),
            ("Haggai", ["haggai", "hag"]),
            ("Zechariah", ["zechariah", "zech", "zec"]),
            ("Malachi", ["malachi", "mal"]),
            ("Matthew", ["matthew", "matt", "mat", "mt"]),
            ("Mark", ["mark", "mrk", "mar", "mk", "mr"]),
            ("Luke", ["luke", "luk", "lk", "lu"]),
            ("John", ["john", "jhn", "joh", "jn"]),
            ("Acts", ["acts", "act", "ac"]),
            ("Romans", ["romans", "roman", "rom", "ro", "rm"]),
            ("1 Corinthians", ["1corinthians", "1corinth", "1cor", "1co"]),
            ("2 Corinthians", ["2corinthians", "2corinth", "2cor", "2co"]),
            ("Galatians", ["galatians", "galatian", "gal", "ga"]),
            ("Ephesians", ["ephesians", "ephes", "eph", "ep"]),
            ("Philippians", ["philippians", "philipp", "phil", "php"]),
            ("Colossians", ["colossians", "coloss", "col"]),
            ("1 Thessalonians", ["1thessalonians", "1thessalon", "1thess", "1th"]),
            ("2 Thessalonians", ["2thessalonians", "2thessalon", "2thess", "2th"]),
            ("1 Timothy", ["1timothy", "1tim", "1ti"]),
            ("2 Timothy", ["2timothy", "2tim", "2ti"]),
            ("Titus", ["titus", "tit"]),
            ("Philemon", ["philemon", "philem", "phlm", "phm"]),
            ("Hebrews", ["hebrews", "hebrew", "heb"]),
            ("James", ["james", "jas", "jam"]),
            ("1 Peter", ["1peter", "1pet", "1pe", "1pt"]),
            ("2 Peter", ["2peter", "2pet", "2pe", "2pt"]),
            ("1 John", ["1john", "1jhn", "1joh", "1jn"]),
            ("2 John", ["2john", "2jhn", "2joh", "2jn"]),
            ("3 John", ["3john", "3jhn", "3joh", "3jn"]),
            ("Jude", ["jude", "jud"]),
            ("Revelation", ["revelation", "revelations", "rev", "re", "rv"]),
        ]
        for (name, keys) in books {
            map[compact(name)] = name
            for key in keys { map[key] = name }
        }
        return map
    }()

    private static func aliasHasPrefix(_ trial: String) -> Bool {
        aliases.keys.contains { $0.hasPrefix(trial) }
    }

    /// The longest book name that starts at `start`. The index sits just after that name.
    static func matchBook(in text: String, from start: String.Index) -> (name: String, next: String.Index)? {
        var index = skipSeparators(text, from: start)
        var compact = ""
        var best: (name: String, next: String.Index)?
        if let prefix = numberPrefix(text, from: index) {
            compact = prefix.digit
            index = prefix.next
            if let name = aliases[compact] {
                best = (name, index)
            }
        }
        while index < text.endIndex {
            let character = text[index]
            if character == " " || character == "\t" || character == "\n" || character == "\r" || character == "." {
                let probe = skipSeparators(text, from: text.index(after: index))
                guard probe < text.endIndex else { break }
                let next = text[probe]
                guard next.isLetter || (next.isNumber && !compact.contains(where: \.isLetter)) else { break }
                let trial = compact + String(next).lowercased()
                guard aliasHasPrefix(trial) else { break }
                index = text.index(after: index)
                continue
            }
            guard character.isLetter || character.isNumber else { break }
            if character.isNumber && compact.contains(where: \.isLetter) { break }
            let trial = compact + String(character).lowercased()
            guard aliasHasPrefix(trial) else { break }
            compact = trial
            index = text.index(after: index)
            if let name = aliases[compact] {
                best = (name, index)
            }
        }
        return best
    }

    private static func numberPrefix(_ text: String, from start: String.Index) -> (digit: String, next: String.Index)? {
        var end = start
        while end < text.endIndex, text[end].isLetter || text[end].isNumber {
            end = text.index(after: end)
        }
        guard end > start else { return nil }
        let token = text[start..<end].lowercased()
        guard let digit = numberWords[token] else { return nil }
        return (digit, end)
    }

    private static func skipSeparators(_ text: String, from start: String.Index) -> String.Index {
        var index = start
        while index < text.endIndex {
            let character = text[index]
            if character == " " || character == "\t" || character == "\n" || character == "\r" || character == "." {
                index = text.index(after: index)
            } else {
                break
            }
        }
        return index
    }
}

private struct Parser {
    let text: String
    var index: String.Index

    init(text: String) {
        self.text = text
        self.index = text.startIndex
    }

    var finished: Bool {
        var copy = self
        copy.skipSpace()
        return copy.index == text.endIndex
    }

    mutating func parseAll() -> [VerseSpan]? {
        guard let (book, next) = BibleReference.matchBook(in: text, from: index) else { return nil }
        index = next
        var current = book
        guard var spans = parseBook(current) else { return nil }
        while true {
            let saved = index
            skipSpace()
            let semicolon = consume(";")
            let andWord = !semicolon && consumeWord("and")
            guard semicolon || andWord else {
                index = saved
                break
            }
            if let (nextBook, nextIndex) = BibleReference.matchBook(in: text, from: index), chapterFollows(nextIndex) {
                index = nextIndex
                current = nextBook
                guard let more = parseBook(current) else { return nil }
                spans.append(contentsOf: more)
                continue
            }
            if let chapter = readNumber(), chapter > 0, var more = parseChapter(book: current, chapter: chapter) {
                guard continueList(book: current, spans: &more) else { return nil }
                spans.append(contentsOf: more)
                continue
            }
            return nil
        }
        return spans
    }

    func chapterFollows(_ next: String.Index) -> Bool {
        var copy = self
        copy.index = next
        return copy.readNumber() != nil
    }

    mutating func parseBook(_ book: String) -> [VerseSpan]? {
        guard let chapter = readNumber(), chapter > 0 else { return nil }
        guard var spans = parseChapter(book: book, chapter: chapter) else { return nil }
        guard continueList(book: book, spans: &spans) else { return nil }
        return spans
    }

    /// Comma-separated verses, or "and" before a verse or chapter, stay with this book.
    /// "and" before another book name is left for the caller.
    mutating func continueList(book: String, spans: inout [VerseSpan]) -> Bool {
        while true {
            let saved = index
            skipSpace()
            guard consume(",") || consumeWord("and") else {
                index = saved
                return true
            }
            if bookFollows() {
                index = saved
                return true
            }
            guard let number = readNumber(), number > 0 else { return false }
            skipSpace()
            if consume(":") {
                guard let more = parseVerseList(book: book, chapter: number) else { return false }
                spans.append(contentsOf: more)
            } else if spans.last?.startVerse == nil {
                spans.append(VerseSpan(book: book, startChapter: number, startVerse: nil, endChapter: number, endVerse: nil))
            } else {
                let chapter = spans.last?.endChapter ?? number
                guard let tail = parseVerseTail(book: book, chapter: chapter, start: number) else { return false }
                spans.append(contentsOf: tail)
            }
        }
    }

    mutating func parseChapter(book: String, chapter: Int) -> [VerseSpan]? {
        skipSpace()
        if consume(":") {
            return parseVerseList(book: book, chapter: chapter)
        }
        if consume("-") {
            guard let endChapter = readNumber(), endChapter > 0 else { return nil }
            var endVerse: Int?
            skipSpace()
            if consume(":") {
                guard let verse = readNumber(), verse > 0 else { return nil }
                endVerse = verse
            }
            return [VerseSpan(book: book, startChapter: chapter, startVerse: nil, endChapter: endChapter, endVerse: endVerse)]
        }
        if peekNumber() != nil {
            guard let verse = readNumber(), verse > 0 else { return nil }
            return parseVerseTail(book: book, chapter: chapter, start: verse)
        }
        return [VerseSpan(book: book, startChapter: chapter, startVerse: nil, endChapter: chapter, endVerse: nil)]
    }

    mutating func parseVerseList(book: String, chapter: Int) -> [VerseSpan]? {
        guard let start = readNumber(), start > 0 else { return nil }
        return parseVerseTail(book: book, chapter: chapter, start: start)
    }

    mutating func parseVerseTail(book: String, chapter: Int, start: Int) -> [VerseSpan]? {
        skipSpace()
        if consume("-") {
            guard let end = readNumber(), end > 0 else { return nil }
            skipSpace()
            if consume(":") {
                guard let endVerse = readNumber(), endVerse > 0 else { return nil }
                return [VerseSpan(book: book, startChapter: chapter, startVerse: start, endChapter: end, endVerse: endVerse)]
            }
            let low = min(start, end)
            let high = max(start, end)
            var spans = [VerseSpan(book: book, startChapter: chapter, startVerse: low, endChapter: chapter, endVerse: high)]
            if peekNumber() != nil, !separatorAhead() {
                guard let extra = readNumber(), extra > 0 else { return nil }
                spans[0].endVerse = max(high, extra)
            }
            return spans
        }
        if peekNumber() != nil, !separatorAhead() {
            guard let end = readNumber(), end > 0 else { return nil }
            let low = min(start, end)
            let high = max(start, end)
            return [VerseSpan(book: book, startChapter: chapter, startVerse: low, endChapter: chapter, endVerse: high)]
        }
        return [VerseSpan(book: book, startChapter: chapter, startVerse: start, endChapter: chapter, endVerse: start)]
    }

    mutating func separatorAhead() -> Bool {
        let saved = index
        skipSpace()
        let comma = peek() == ","
        let semi = peek() == ";"
        let and = consumeWord("and")
        index = saved
        return comma || semi || and
    }

    mutating func bookFollows() -> Bool {
        BibleReference.matchBook(in: text, from: index) != nil
    }

    mutating func skipSpace() {
        while index < text.endIndex {
            let character = text[index]
            if character == " " || character == "\t" || character == "\n" || character == "\r" || character == "." {
                index = text.index(after: index)
            } else {
                break
            }
        }
    }

    mutating func peek() -> Character? {
        skipSpace()
        guard index < text.endIndex else { return nil }
        return text[index]
    }

    func peekNumber() -> Int? {
        var copy = self
        return copy.readNumber()
    }

    mutating func readNumber() -> Int? {
        skipSpace()
        guard index < text.endIndex, text[index].isNumber else { return nil }
        var value = 0
        while index < text.endIndex, text[index].isNumber {
            value = value * 10 + Int(String(text[index]))!
            if value > 300 { return nil }
            index = text.index(after: index)
        }
        return value > 0 ? value : nil
    }

    mutating func consume(_ character: Character) -> Bool {
        skipSpace()
        guard index < text.endIndex, text[index] == character else { return false }
        index = text.index(after: index)
        return true
    }

    mutating func consumeWord(_ word: String) -> Bool {
        skipSpace()
        guard let end = text.index(index, offsetBy: word.count, limitedBy: text.endIndex) else { return false }
        guard text[index..<end].lowercased() == word else { return false }
        if end < text.endIndex, text[end].isLetter || text[end].isNumber { return false }
        index = end
        return true
    }
}
