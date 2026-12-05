import Foundation

// Written by the PC worker (pa11-swift-lyric-chords).
public enum LyricChords {
    public static func strip(_ line: String) -> String {
        var out = ""
        var i = line.startIndex
        while i < line.endIndex {
            if line[i] == "[" {
                let close = line[i...].firstIndex(of: "]")
                if let close = close {
                    i = line.index(after: close)
                } else {
                    out.append(line[i])
                    i = line.index(after: i)
                }
            } else {
                out.append(line[i])
                i = line.index(after: i)
            }
        }
        return out.split(whereSeparator: { $0 == " " || $0 == "\t" }).joined(separator: " ")
    }
}
