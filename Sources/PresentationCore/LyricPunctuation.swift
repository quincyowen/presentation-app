import Foundation

/// Imported song lyrics drop punctuation (commas, periods and the like). Apostrophes inside words ("don't",
/// "God's") and hyphens inside words stay. Only the song import uses this: scripture and sermon notes keep every
/// mark, and anything typed by hand later is never touched.
public enum LyricPunctuation {
    private static let dropped: Set<Character> = [
        ",", ".", ";", ":", "!", "?", "\"", "“", "”", "„", "…", "–", "—", "¡", "¿", "«", "»",
    ]

    public static func strip(_ line: String) -> String {
        let chars = Array(line)
        var out = ""
        for (i, c) in chars.enumerated() {
            if dropped.contains(c) { out.append(" "); continue }
            if c == "'" || c == "‘" || c == "’" {
                let before = i > 0 && chars[i - 1].isLetter
                let after = i + 1 < chars.count && chars[i + 1].isLetter
                if before && after { out.append("'") } else if before && i > 0 && chars[i - 1] == "s" { out.append("'") } else { out.append(" ") }
                continue
            }
            if c == "-" {
                let before = i > 0 && chars[i - 1].isLetter
                let after = i + 1 < chars.count && chars[i + 1].isLetter
                out.append(before && after ? "-" : " ")
                continue
            }
            out.append(c)
        }
        return out.split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ")
    }

    /// Strips every lyric line of a reflow text; group labels and break markers are left as they are.
    public static func stripLyrics(_ text: String) -> String {
        text.components(separatedBy: "\n").map { line in
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.isEmpty || Reflow.isGroupLabel(t) || ChartParser.isSlideBreak(t) { return t }
            return strip(t)
        }.joined(separator: "\n")
    }
}

/// ProPresenter-style Reflow: a song is one block of text. "[Group]" lines name groups, a blank line (or "---")
/// starts a new slide, and nothing else re-splits the slides.
public enum Reflow {
    /// Song rules that keep exactly the breaks written in the text.
    public static let rulesText = "lines_per_slide=99\nblank_lines_break=yes"

    public static var rules: LyricRules { LyricRulesParser.parse(rulesText) }

    public static func isGroupLabel(_ line: String) -> Bool {
        let t = line.trimmingCharacters(in: .whitespaces)
        return t.hasPrefix("[") && t.hasSuffix("]") && t.count > 2 && !ChartParser.isSlideBreak(t)
    }

    /// Slides as the Reflow text makes them.
    public static func slides(_ text: String) -> [LyricSlide] {
        var groups: [(label: String, slides: [[String]])] = []
        var label = "Verse 1"
        var current: [String] = []
        var slides: [[String]] = []
        func flushSlide() {
            if !current.isEmpty { slides.append(current) }
            current = []
        }
        func flushGroup() {
            flushSlide()
            if !slides.isEmpty { groups.append((label, slides)) }
            slides = []
        }
        for raw in text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if isGroupLabel(line) {
                flushGroup()
                label = String(line.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
            } else if line.isEmpty || ChartParser.isSlideBreak(line) {
                flushSlide()
            } else {
                current.append(line)
            }
        }
        flushGroup()
        return groups.flatMap { g in g.slides.map { LyricSlide(section: g.label, lines: $0) } }
    }

    /// Reflow text for slides: a "[Group]" line when the group changes, a blank line between slides.
    public static func text(from slides: [LyricSlide]) -> String {
        var out: [String] = []
        var last: String?
        for slide in slides {
            if slide.section != last {
                if !out.isEmpty { out.append("") }
                out.append("[\(slide.section)]")
                last = slide.section
            } else {
                out.append("")
            }
            out.append(contentsOf: slide.lines)
        }
        return out.joined(separator: "\n")
    }
}

extension CatalogSong {
    /// True when the song keeps exactly the breaks written in its Reflow text (imported or reflowed songs).
    public var usesReflow: Bool { lyricRules == Reflow.rulesText }

    /// The song's slides: Reflow breaks for reflowed songs, the lyric rules for the rest.
    public func slides(defaultRules: LyricRules = LyricRules()) -> [LyricSlide] {
        if usesReflow { return Reflow.slides(lyrics) }
        let rules = lyricRules.map { LyricRulesParser.parse($0) } ?? defaultRules
        return LyricImporter.slides(from: lyrics, rules: rules)
    }
}
