import Foundation

// Written by the Mac worker (pa13-swift-lyric-rules-summary).
public enum LyricRulesSummary {
    public static func text(_ rules: LyricRules) -> String {
        var parts: [String] = []
        
        // 1. Lines per slide
        if rules.linesPerSlide == 1 {
            parts.append("1 line per slide")
        } else {
            parts.append("\(rules.linesPerSlide) lines per slide")
        }
        
        // 2. Wrap at maxLineLength
        if rules.maxLineLength > 0 {
            parts.append("wrap at \(rules.maxLineLength)")
        }
        
        // 3. Text style
        switch rules.textStyle.lowercased() {
        case "upper":
            parts.append("UPPER CASE")
        case "lower":
            parts.append("lower case")
        case "sentence":
            parts.append("Sentence case")
        default:
            break
        }
        
        // 4. Chords removed
        if rules.stripChords {
            parts.append("chords removed")
        }
        
        // 5. Blank lines ignored
        if !rules.blankLinesBreakSlides {
            parts.append("blank lines ignored")
        }
        
        return parts.joined(separator: ", ")
    }
}
