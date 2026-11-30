import Foundation

// Stub for the PC worker: replace the body. The API is final.
public enum SlugText {
    public static func dashed(_ text: String) -> String {
        let lowercasedText = text.lowercased()
        var result = ""
        var inNonAlphaNumeric = true
        
        for char in lowercasedText {
            if (char >= "a" && char <= "z") || (char >= "0" && char <= "9") {
                result.append(char)
                inNonAlphaNumeric = false
            } else {
                if !inNonAlphaNumeric {
                    result.append("-")
                    inNonAlphaNumeric = true
                }
            }
        }
        
        // Remove leading and trailing dashes
        if result.hasPrefix("-") {
            result.removeFirst()
        }
        if result.hasSuffix("-") {
            result.removeLast()
        }
        
        return result
    }
}
