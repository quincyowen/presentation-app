import Foundation

// Written by the PC worker (pa11-swift-lyric-wrap).
public enum LyricWrap {
    public static func wrap(_ line: String, maxLength: Int) -> [String] {
        let words = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        if words.isEmpty { return [] }
        if maxLength <= 0 { return [words.joined(separator: " ")] }
        
        var lines: [String] = []
        var current = ""
        for word in words {
            if current.isEmpty {
                current = word
            } else if current.count + 1 + word.count <= maxLength {
                current += " " + word
            } else {
                lines.append(current)
                current = word
            }
        }
        lines.append(current)
        return lines
    }
}
