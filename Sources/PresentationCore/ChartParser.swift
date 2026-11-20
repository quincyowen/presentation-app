import Foundation

public enum ChartParser {
    public static func stripChords(_ line: String) -> String {
        let stripped = line.replacingOccurrences(of: "\\[[^\\]]+\\]", with: "", options: .regularExpression)
        return collapseSpaces(stripped)
    }

    /// A blank line or a `---` / `***` / `===` / `[slide]` line starts a new slide. Headers still start a section.
    public static func isSlideBreak(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed == "---" || trimmed == "***" || trimmed == "===" || trimmed.compare("[slide]", options: .caseInsensitive) == .orderedSame
    }

    public static func sections(from chart: String) -> [(label: String, lines: [String])] {
        sectionChunks(from: chart).map { ($0.label, $0.chunks.flatMap { $0 }) }
    }

    /// Lyric groups between blank lines and explicit markers. A header starts a new section.
    public static func sectionChunks(from chart: String) -> [(label: String, chunks: [[String]])] {
        var result: [(label: String, chunks: [[String]])] = []
        var currentLabel = "Section"
        var chunk: [String] = []
        var chunks: [[String]] = []
        func flushChunk() {
            let lines = chunk.map(stripChords).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            if !lines.isEmpty { chunks.append(lines) }
            chunk = []
        }
        func flushSection() {
            flushChunk()
            if !chunks.isEmpty { result.append((currentLabel, chunks)) }
            chunks = []
        }
        let normalized = chart.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        for raw in normalized.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw).trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || isSlideBreak(line) {
                flushChunk()
                continue
            }
            if isHeader(line) {
                flushSection()
                currentLabel = normalizeHeader(line)
            } else {
                chunk.append(line)
            }
        }
        flushSection()
        return result
    }

    /// Breaks stored beside the chart: after this many lyric lines in the section, start a new slide.
    public static func slideBreakMarks(in chart: String) -> [(section: String, afterLine: Int)] {
        sectionChunks(from: chart).flatMap { section in
            var count = 0
            var marks: [(String, Int)] = []
            for (index, chunk) in section.chunks.enumerated() {
                count += chunk.count
                if index < section.chunks.count - 1 { marks.append((section.label, count)) }
            }
            return marks
        }
    }

    /// Used when a Planning App bundle kept `slide_breaks` but the chart text has no blank lines.
    public static func apply(marks: [(section: String, afterLine: Int)], to sections: [(label: String, chunks: [[String]])]) -> [(label: String, chunks: [[String]])] {
        sections.map { section in
            let cuts = marks.filter { $0.section.compare(section.label, options: .caseInsensitive) == .orderedSame }.map(\.afterLine).sorted()
            guard section.chunks.count == 1, !cuts.isEmpty else { return section }
            let lines = section.chunks[0]
            var chunks: [[String]] = []
            var start = 0
            for after in cuts where after > start && after < lines.count {
                chunks.append(Array(lines[start..<after]))
                start = after
            }
            if start < lines.count { chunks.append(Array(lines[start..<lines.count])) }
            let kept = chunks.filter { !$0.isEmpty }
            return (section.label, kept.isEmpty ? section.chunks : kept)
        }
    }

    public static func reflowChunks(_ chunks: [[String]], perSlide: Int) -> [[String]] {
        chunks.flatMap { reflow($0, perSlide: perSlide) }
    }

    /// Splits lyric lines into slides. Extra lines become the next slide. Text is never squeezed onto one slide.
    public static func reflow(_ lines: [String], perSlide: Int) -> [[String]] {
        let cap = max(1, perSlide)
        var slides: [[String]] = []
        var index = 0
        while index < lines.count {
            let end = min(index + cap, lines.count)
            slides.append(Array(lines[index..<end]))
            index = end
        }
        return slides
    }

    public static func isHeader(_ line: String) -> Bool {
        let normalized = normalizeHeader(line)
        if aliasTargets.keys.contains(fold(normalized)) { return true }
        let letters = normalized.filter(\.isLetter)
        guard !letters.isEmpty else { return false }
        return letters.allSatisfy(\.isUppercase) && !normalized.contains("[")
    }

    public static func normalizeHeader(_ line: String) -> String {
        var text = line.trimmingCharacters(in: .whitespaces)
        text = text.trimmingCharacters(in: CharacterSet(charactersIn: "[]:"))
        if let range = text.range(of: #"\s*(\(|\[)?\s*(x\s*)?\d+\s*x?\s*(\)|\])?\s*$"#, options: [.regularExpression, .caseInsensitive]) {
            let tail = text[range].lowercased()
            if tail.contains("x") || tail.contains("(") || tail.contains("[") {
                text.removeSubrange(range)
            }
        }
        return collapseSpaces(text)
    }

    private static func collapseSpaces(_ text: String) -> String {
        text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    private static func fold(_ text: String) -> String {
        collapseSpaces(text).replacingOccurrences(of: "-", with: " ").lowercased()
    }

    private static let aliasTargets: [String: String] = [
        "v": "Verse 1", "v1": "Verse 1", "verse": "Verse 1", "verse 1": "Verse 1",
        "v2": "Verse 2", "verse 2": "Verse 2", "v3": "Verse 3", "verse 3": "Verse 3",
        "c": "Chorus", "chorus": "Chorus", "chorus 1": "Chorus",
        "b": "Bridge", "bridge": "Bridge", "pc": "Pre-Chorus", "pre chorus": "Pre-Chorus",
        "i": "Intro", "intro": "Intro", "tag": "Tag", "outro": "Outro",
    ]
}

public enum PlanBuilder {
    public static func slides(chart: String, itemID: UUID, title: String, type: ItemType, reference: String?, linesPerSlide: Int, sequence: [String]?) -> [PlanSlide] {
        let parsed = ChartParser.sections(from: chart)
        let ordered: [(label: String, lines: [String])]
        if let sequence, !sequence.isEmpty {
            ordered = sequence.compactMap { token in
                let folded = token.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
                return parsed.first { $0.label.caseInsensitiveCompare(folded) == .orderedSame || $0.label.caseInsensitiveCompare(token) == .orderedSame }
            }
        } else {
            ordered = parsed
        }
        let source = ordered.isEmpty ? parsed : ordered
        var slides: [PlanSlide] = []
        for section in source {
            for group in ChartParser.reflow(section.lines, perSlide: linesPerSlide) {
                slides.append(PlanSlide(
                    id: UUID(),
                    itemID: itemID,
                    itemTitle: title,
                    itemType: type,
                    sectionLabel: section.label,
                    lines: group,
                    reference: reference
                ))
            }
        }
        return slides
    }
}
