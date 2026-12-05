import Foundation

// Written by the Mac worker (pa17b-swift-song-line-edit).
public enum SongLineEdit {
    public static func move(_ lines: [String], from: Int, to: Int) -> [String] {
        // When from or to is outside 0..<lines.count, or from == to, return lines unchanged
        guard from >= 0 && from < lines.count && to >= 0 && to < lines.count && from != to else {
            return lines
        }
        
        var copy = lines
        let item = copy.remove(at: from)
        copy.insert(item, at: to)
        return copy
    }

    public static func join(_ lines: [String], at: Int) -> [String] {
        // When at < 0 or at + 1 >= lines.count return lines unchanged
        guard at >= 0 && at + 1 < lines.count else {
            return lines
        }
        
        var copy = lines
        let firstLine = lines[at].trimmingCharacters(in: .whitespacesAndNewlines)
        let secondLine = lines[at + 1].trimmingCharacters(in: .whitespacesAndNewlines)
        
        // If one is empty after trimming, keep only the other
        if firstLine.isEmpty {
            copy.replaceSubrange(at...(at + 1), with: [secondLine])
        } else if secondLine.isEmpty {
            copy.replaceSubrange(at...(at + 1), with: [firstLine])
        } else {
            let joined = "\(firstLine) \(secondLine)"
            copy.replaceSubrange(at...(at + 1), with: [joined])
        }
        
        return copy
    }

    public static func split(_ lines: [String], at: Int, offset: Int) -> [String] {
        // When at is outside 0..<lines.count or offset < 1 or offset >= lines[at].count return lines unchanged
        guard at >= 0 && at < lines.count && offset >= 1 && offset < lines[at].count else {
            return lines
        }
        
        var copy = lines
        let chars = Array(lines[at])
        let first = String(chars[..<offset])
        let rest = String(chars[offset...])
        copy.replaceSubrange(at...at, with: [first, rest])
        return copy
    }
}
