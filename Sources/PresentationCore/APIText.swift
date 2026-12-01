import Foundation

// Written by the PC worker (pa8-swift-api-text).
public enum APIText {
    public static func clean(_ value: Any?) -> String {
        if let stringValue = value as? String {
            return stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            return ""
        }
    }
}
