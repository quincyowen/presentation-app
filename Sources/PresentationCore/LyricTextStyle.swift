import Foundation

extension String {
    func capitalizingFirstLetter() -> String {
        return prefix(1).uppercased() + dropFirst()
    }
}

// Written by the PC worker (pa11-swift-lyric-text-style).
public enum LyricTextStyle {
    public static func apply(_ line: String, style: String) -> String {
        let trimmedStyle = style.trimmingCharacters(in: .whitespaces).lowercased()
        
        switch trimmedStyle {
        case "upper":
            return line.uppercased()
        case "lower":
            return line.lowercased()
        case "sentence":
            guard !line.isEmpty else { return "" }
            return line.lowercased().capitalizingFirstLetter()
        default:
            return line
        }
    }
}
