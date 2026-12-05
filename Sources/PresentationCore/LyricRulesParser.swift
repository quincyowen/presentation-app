import Foundation

// Written by the PC worker (pa11-swift-lyric-rules-parse).
public enum LyricRulesParser {
    public static func parse(_ text: String?) -> LyricRules {
        var rules = LyricRules()
        guard let text = text else { return rules }
        
        for raw in text.split(whereSeparator: { $0 == "\n" || $0 == "\r" }) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            
            guard let idx = line.firstIndex(where: { $0 == "=" || $0 == ":" }) else { continue }
            let key = String(line[..<idx]).trimmingCharacters(in: .whitespaces).lowercased()
            let value = String(line[line.index(after: idx)...]).trimmingCharacters(in: .whitespaces).lowercased()
            
            switch key {
            case "lines_per_slide":
                if let n = Int(value) {
                    rules.linesPerSlide = min(8, max(1, n))
                }
            case "max_line_length":
                if let n = Int(value), n >= 0 {
                    if n == 0 {
                        rules.maxLineLength = 0
                    } else {
                        rules.maxLineLength = min(120, max(10, n))
                    }
                }
            case "text_style":
                switch value {
                case "none", "upper", "lower", "sentence":
                    rules.textStyle = value
                default:
                    break
                }
            case "strip_chords":
                if let boolValue = parseBool(value) {
                    rules.stripChords = boolValue
                }
            case "blank_lines_break":
                if let boolValue = parseBool(value) {
                    rules.blankLinesBreakSlides = boolValue
                }
            default:
                break
            }
        }
        
        return rules
    }
    
    private static func parseBool(_ v: String) -> Bool? {
        switch v {
        case "yes", "true", "on", "1":
            return true
        case "no", "false", "off", "0":
            return false
        default:
            return nil
        }
    }
}
