import Foundation

// Written by the PC worker (pa11-swift-bonjour-display-name).
public enum BonjourNames {
    public static func display(_ raw: String) -> String {
        var result = raw.replacingOccurrences(of: "\\032", with: " ")
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let range = result.range(of: #" \(\d+\)$"#, options: .regularExpression) {
            result.removeSubrange(range)
        }
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
