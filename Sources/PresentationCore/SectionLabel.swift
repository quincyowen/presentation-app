import Foundation

// Written by the PC worker (pa11-swift-section-label).
public enum SectionLabel {
    public static func normalize(_ label: String) -> String {
        let trimmed = label.trimmingCharacters(in: CharacterSet(charactersIn: "[]: \t"))
        var spaced = ""
        var previous: Character? = nil
        for c in trimmed {
            if let p = previous, p.isLetter, c.isNumber {
                spaced.append(" ")
            }
            spaced.append(c)
            previous = c
        }
        let words = spaced.split(whereSeparator: { $0 == " " || $0 == "\t" }).map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }
        return words.joined(separator: " ")
    }
}
