import Foundation

// Written by the PC worker (pa6-swift-stage-text).
public enum StageText {
    public static func clean(_ text: String) -> String {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let truncatedText = trimmedText.prefix(140)
        return String(truncatedText)
    }
}
