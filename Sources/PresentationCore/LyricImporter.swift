import Foundation

public struct LyricSlide: Equatable {
    public var section: String
    public var lines: [String]

    public init(section: String, lines: [String]) {
        self.section = section
        self.lines = lines
    }
}

public enum SectionTone: String, Equatable {
    case verse
    case chorus
    case bridge
    case other

    public static func tone(for label: String) -> SectionTone {
        let folded = label.lowercased()
        if folded.contains("chorus") || folded.contains("refrain") { return .chorus }
        if folded.contains("bridge") { return .bridge }
        if folded.contains("verse") { return .verse }
        return .other
    }
}

public enum SectionLabel {
    public static func display(_ raw: String) -> String {
        let normalized = ChartParser.normalizeHeader(raw)
        let folded = normalized.replacingOccurrences(of: "-", with: " ").lowercased()
        let names = [
            "v": "Verse 1", "v1": "Verse 1", "verse": "Verse 1", "verse 1": "Verse 1",
            "v2": "Verse 2", "verse 2": "Verse 2", "v3": "Verse 3", "verse 3": "Verse 3",
            "v4": "Verse 4", "verse 4": "Verse 4", "v5": "Verse 5", "verse 5": "Verse 5",
            "c": "Chorus", "chorus": "Chorus", "chorus 1": "Chorus",
            "b": "Bridge", "bridge": "Bridge",
            "refrain": "Refrain", "pre chorus": "Pre-Chorus", "pc": "Pre-Chorus",
            "intro": "Intro", "tag": "Tag", "outro": "Outro", "ending": "Ending",
            "welcome": "Welcome", "announcement": "Announcement", "announcements": "Announcement",
        ]
        if let named = names[folded] { return named }
        if !normalized.isEmpty, normalized == normalized.uppercased(), normalized.contains(where: \.isLetter) {
            return normalized.lowercased().capitalized
        }
        return normalized.isEmpty ? "Section" : normalized
    }
}

/// Reads the line-oriented rules file that `LyricRulesWriter` emits.
public enum LyricRulesFile {
    public static func parse(_ text: String) -> LyricRules {
        var rules = LyricRules()
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        for raw in normalized.split(separator: "\n", omittingEmptySubsequences: false) {
            let parts = raw.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { continue }
            switch parts[0] {
            case "lines_per_slide":
                rules.linesPerSlide = max(1, Int(parts[1]) ?? rules.linesPerSlide)
            case "max_line_length":
                rules.maxLineLength = max(0, Int(parts[1]) ?? 0)
            case "text_style":
                rules.textStyle = parts[1]
            case "strip_chords":
                rules.stripChords = parts[1].caseInsensitiveCompare("yes") == .orderedSame
            case "blank_lines_break":
                rules.blankLinesBreakSlides = parts[1].caseInsensitiveCompare("yes") == .orderedSame
            default:
                break
            }
        }
        return rules
    }
}

/// Splits pasted lyrics into slides. Section labels come from the chart parser.
/// Grouping, line count, and text style come from the round-11 lyric rules.
public enum LyricImporter {
    public static func slides(from lyrics: String, rules: LyricRules = LyricRules()) -> [LyricSlide] {
        let normalized = lyrics.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        var sections: [(label: String, lines: [String])] = []
        var label = "Section"
        var bucket: [String] = []

        func flush() {
            if bucket.contains(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) {
                sections.append((label, bucket))
            }
            bucket = []
        }

        for raw in normalized.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw).trimmingCharacters(in: .whitespaces)
            if ChartParser.isSlideBreak(line) {
                bucket.append("")
                continue
            }
            if isSectionLabel(line) {
                flush()
                label = SectionLabel.display(line)
                continue
            }
            var text = line
            if rules.stripChords {
                text = ChartParser.stripChords(text).trimmingCharacters(in: .whitespaces)
            }
            if text.isEmpty {
                if line.isEmpty { bucket.append("") }
                continue
            }
            let styled = LyricTextStyle.apply(text, style: rules.textStyle)
            if rules.maxLineLength > 0 {
                bucket.append(contentsOf: wrap(styled, limit: rules.maxLineLength))
            } else {
                bucket.append(styled)
            }
        }
        flush()

        var slides: [LyricSlide] = []
        for section in sections {
            let groups = LyricSlides.group(section.lines, linesPerSlide: max(1, rules.linesPerSlide), blankLinesBreak: rules.blankLinesBreakSlides)
            for group in groups where !group.isEmpty {
                slides.append(LyricSlide(section: section.label, lines: group))
            }
        }
        return slides
    }

    private static func isSectionLabel(_ line: String) -> Bool {
        guard !line.isEmpty else { return false }
        if ChartParser.isHeader(line) { return true }
        let folded = ChartParser.normalizeHeader(line).replacingOccurrences(of: "-", with: " ").lowercased()
        if ["refrain", "ending", "welcome", "announcement", "announcements"].contains(folded) { return true }
        // The chart parser only aliases Verse 1–3. Later verses are still section labels.
        return folded.range(of: #"^(verse|chorus|bridge|tag|refrain|ending)\s+\d+$"#, options: .regularExpression) != nil
    }

    private static func wrap(_ line: String, limit: Int) -> [String] {
        guard limit > 0, line.count > limit else { return [line] }
        var rows: [String] = []
        var current = ""
        for word in line.split(separator: " ").map(String.init) {
            let next = current.isEmpty ? word : current + " " + word
            if next.count > limit, !current.isEmpty {
                rows.append(current)
                current = word
            } else {
                current = next
            }
        }
        if !current.isEmpty { rows.append(current) }
        return rows.isEmpty ? [line] : rows
    }
}
