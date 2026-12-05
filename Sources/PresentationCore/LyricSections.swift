import Foundation

// Written by the Mac worker (pa13-swift-lyric-sections).
public struct LyricSection: Equatable {
    public var label: String
    public var lines: [String]

    public init(label: String, lines: [String]) {
        self.label = label
        self.lines = lines
    }
}

public enum LyricSections {
    private static let words: Set<String> = [
        "verse", "chorus", "pre", "prechorus", "bridge", "intro", "outro",
        "tag", "ending", "interlude", "instrumental", "refrain", "vamp"
    ]
    
    private static func isHeader(_ trimmed: String) -> Bool {
        // Check condition (a): starts with [ and ends with ], contains exactly one [, inner text starts with a section word
        if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") && trimmed.filter({ $0 == "[" }).count == 1 {
            let innerText = String(trimmed.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
            let leadingLetters = String(innerText.lowercased().prefix(while: { $0.isLetter }))
            return words.contains(leadingLetters)
        }
        
        // Check condition (b): ends with :, contains no [, starts with a section word
        if trimmed.hasSuffix(":") && !trimmed.contains("[") {
            let leadingLetters = String(trimmed.lowercased().prefix(while: { $0.isLetter }))
            return words.contains(leadingLetters)
        }
        
        return false
    }
    
    public static func split(_ chart: String) -> [LyricSection] {
        var sections: [LyricSection] = [LyricSection(label: "", lines: [])]
        
        for line in chart.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if isHeader(trimmed) {
                // Start a new section
                let label = SectionLabel.normalize(trimmed)
                sections.append(LyricSection(label: label, lines: []))
            } else {
                // Add to current section
                sections[sections.count - 1].lines.append(trimmed)
            }
        }
        
        // Remove leading and trailing empty lines from each section, and drop empty sections
        for i in 0..<sections.count {
            var s = sections[i]
            
            // Trim leading empty lines
            while let first = s.lines.first, first.isEmpty {
                s.lines.removeFirst()
            }
            
            // Trim trailing empty lines
            while let last = s.lines.last, last.isEmpty {
                s.lines.removeLast()
            }
            
            sections[i] = s
        }
        
        // Filter out sections with no lines left
        return sections.filter { !$0.lines.isEmpty }
    }
}
