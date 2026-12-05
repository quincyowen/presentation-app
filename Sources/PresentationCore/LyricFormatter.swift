import Foundation

// Written by the Mac worker (pa13-swift-lyric-formatter).
public enum LyricFormatter {
    /// Turns a chord chart into slides (each slide is its lines) using the lyric rules.
    public static func slides(chart: String, rules: LyricRules) -> [[String]] {
        var lines: [String] = []
        for line in chart.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                lines.append("")
                continue
            }
            if LyricChords.strip(trimmed).isEmpty {
                continue
            }
            var text = rules.stripChords ? LyricChords.strip(trimmed) : trimmed
            text = LyricTextStyle.apply(text, style: rules.textStyle)
            if rules.maxLineLength > 0 {
                lines.append(contentsOf: LyricWrap.wrap(text, maxLength: rules.maxLineLength))
            } else {
                lines.append(text)
            }
        }
        return LyricSlides.group(lines, linesPerSlide: rules.linesPerSlide, blankLinesBreak: rules.blankLinesBreakSlides)
    }
}
