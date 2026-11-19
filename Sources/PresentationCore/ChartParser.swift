import Foundation

public enum ChartParser {
    public static func stripChords(_ line: String) -> String {
        let stripped = line.replacingOccurrences(of: "\\[[^\\]]+\\]", with: "", options: .regularExpression)
        return collapseSpaces(stripped)
    }

    public static func sections(from chart: String) -> [(label: String, lines: [String])] {
        var result: [(label: String, lines: [String])] = []
        var currentLabel = "Section"
        var current: [String] = []
        func flush() {
            let lines = current.map(stripChords).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if !lines.isEmpty {
                result.append((currentLabel, lines))
            }
            current = []
        }
        for raw in chart.split(whereSeparator: \.isNewline) {
            let line = String(raw).trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            if isHeader(line) {
                flush()
                currentLabel = normalizeHeader(line)
            } else {
                current.append(line)
            }
        }
        flush()
        return result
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
