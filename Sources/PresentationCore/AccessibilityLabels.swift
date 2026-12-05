import Foundation

// Written by the Mac worker (pa17b-swift-accessibility-labels).
public enum AccessibilityLabels {
    public static func output(name: String, kind: String, enabled: Bool, available: Bool) -> String {
        var result = ""
        
        // Handle name trimming or default
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let nameText = trimmedName.isEmpty ? "Unnamed output" : trimmedName
        
        // Handle kind trimming or default
        let trimmedKind = kind.trimmingCharacters(in: .whitespacesAndNewlines)
        let kindText = trimmedKind.isEmpty ? "unknown type" : trimmedKind
        
        // Build base text
        result = "\(nameText), \(kindText)"
        
        // Add status modifiers
        if !enabled {
            result += ", off"
        }
        
        if !available {
            result += ", not available"
        }
        
        return result
    }

    public static func slide(index: Int, count: Int, text: String, isLive: Bool) -> String {
        // Handle no slides case
        if count <= 0 {
            return "No slides"
        }
        
        // Process text - trim and replace newlines with spaces
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let processedText = trimmedText.isEmpty ? "blank" : trimmedText.replacingOccurrences(of: "\n", with: " ")
        
        // Build slide text
        var result = "Slide \(index + 1) of \(count), \(processedText)"
        
        // Add live indicator if needed
        if isLive {
            result += ", live"
        }
        
        return result
    }
}
