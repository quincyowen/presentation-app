import Foundation

/// Breaks resolved verses into slide lines. Verse numbers stay on every line, including a wrap,
/// and each slide carries the reference for the verses actually on it.
public enum ScriptureSlides {
    public static func split(_ verses: [ResolvedVerse], maxLines: Int, maxCharacters: Int, translation: String) -> [ScriptureSlideText] {
        let lineCap = max(1, maxLines)
        var slides: [ScriptureSlideText] = []
        var lines: [String] = []
        var onSlide: [ResolvedVerse] = []

        func flush() {
            guard !lines.isEmpty else { return }
            slides.append(ScriptureSlideText(lines: lines, footer: footer(onSlide, translation: translation)))
            lines = []
            onSlide = []
        }

        for verse in verses {
            let wrapped = wrap(verse, maxCharacters: maxCharacters)
            for line in wrapped {
                if lines.count == lineCap { flush() }
                lines.append(line)
                if onSlide.last?.chapter != verse.chapter || onSlide.last?.verse != verse.verse {
                    onSlide.append(verse)
                }
            }
        }
        flush()
        return slides
    }

    static func wrap(_ verse: ResolvedVerse, maxCharacters: Int) -> [String] {
        let words = verse.text.split(whereSeparator: \.isWhitespace).map(String.init)
        let prefix = "\(verse.verse) "
        guard !words.isEmpty else { return [] }
        if maxCharacters <= 0 {
            return [prefix + words.joined(separator: " ")]
        }
        var lines: [String] = []
        var current = ""
        for word in words {
            if current.isEmpty {
                current = prefix + word
                continue
            }
            let candidate = current + " " + word
            if candidate.count <= maxCharacters {
                current = candidate
            } else {
                lines.append(current)
                current = prefix + word
            }
        }
        if !current.isEmpty { lines.append(current) }
        return lines
    }

    static func footer(_ verses: [ResolvedVerse], translation: String) -> String {
        let body = reference(verses)
        let abbr = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        return abbr.isEmpty ? body : "\(body) \(abbr)"
    }

    static func reference(_ verses: [ResolvedVerse]) -> String {
        guard let first = verses.first else { return "" }
        if isContiguous(verses), let last = verses.last {
            if first.chapter == last.chapter {
                if first.verse == last.verse { return "\(first.book) \(first.chapter):\(first.verse)" }
                return "\(first.book) \(first.chapter):\(first.verse)-\(last.verse)"
            }
            return "\(first.book) \(first.chapter):\(first.verse)-\(last.chapter):\(last.verse)"
        }
        if verses.allSatisfy({ $0.book == first.book && $0.chapter == first.chapter }) {
            let bits = verses.map { "\($0.verse)" }.joined(separator: ", ")
            return "\(first.book) \(first.chapter):\(bits)"
        }
        return verses.map(\.reference).joined(separator: "; ")
    }

    private static func isContiguous(_ verses: [ResolvedVerse]) -> Bool {
        guard verses.count > 1 else { return true }
        for index in 1..<verses.count {
            let previous = verses[index - 1]
            let next = verses[index]
            if previous.book != next.book { return false }
            if previous.chapter == next.chapter && next.verse == previous.verse + 1 { continue }
            if next.chapter == previous.chapter + 1 && next.verse == 1 && previous.verse == previous.versesInChapter {
                continue
            }
            return false
        }
        return true
    }
}
