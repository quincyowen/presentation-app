import Foundation

// Written by the PC worker (pa11-swift-lyric-rules-render).
public enum LyricRulesWriter {
    public static func render(_ rules: LyricRules) -> String {
        var result = ""
        result += "lines_per_slide = \(rules.linesPerSlide)\n"
        result += "max_line_length = \(rules.maxLineLength)\n"
        result += "text_style = \(rules.textStyle)\n"
        result += "strip_chords = \(rules.stripChords ? "yes" : "no")\n"
        result += "blank_lines_break = \(rules.blankLinesBreakSlides ? "yes" : "no")\n"
        return result
    }
}
