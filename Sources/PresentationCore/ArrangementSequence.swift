import Foundation

// Written by the Mac worker (pa14-swift-arrangement-sequence).
public struct ArrangedSection: Equatable {
    public var label: String
    public var lines: [String]

    public init(label: String, lines: [String]) {
        self.label = label
        self.lines = lines
    }
}

public enum ArrangementSequence {
    public static func expand(order: [String], sections: [String: [String]]) -> [ArrangedSection] {
        var result: [ArrangedSection] = []
        let keys = sections.keys.sorted()
        
        for entry in order {
            var label = entry.trimmingCharacters(in: .whitespacesAndNewlines)
            var count = 1
            
            // Check for repeat suffix
            let parts = label.components(separatedBy: " ")
            if parts.count >= 2,
               let last = parts.last,
               last.count == 2,
               last.lowercased().hasPrefix("x"),
               let n = Int(String(last.dropFirst())),
               n >= 1 {
                count = n
                label = parts.dropLast().joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            }
            
            // Skip empty labels
            guard !label.isEmpty else {
                continue
            }
            
            // Find the section key
            let key: String?
            if sections[label] != nil {
                key = label
            } else {
                key = keys.first { $0.lowercased() == label.lowercased() }
            }
            
            // Skip if no key found
            guard let foundKey = key else {
                continue
            }
            
            // Append the section count times
            for _ in 0..<count {
                result.append(ArrangedSection(label: foundKey, lines: sections[foundKey]!))
            }
        }
        
        return result
    }
}
