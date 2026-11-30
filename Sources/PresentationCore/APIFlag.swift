import Foundation

// Written by the PC worker (pa8-swift-api-flag).
public enum APIFlag {
    public static func value(_ value: Any?, fallback: Bool) -> Bool {
        if let boolValue = value as? Bool {
            return boolValue
        } else if let stringValue = value as? String {
            let trimmedValue = stringValue.trimmingCharacters(in: .whitespaces).lowercased()
            if ["true", "1", "on", "yes"].contains(trimmedValue) {
                return true
            } else if ["false", "0", "off", "no"].contains(trimmedValue) {
                return false
            } else {
                return fallback
            }
        } else {
            return fallback
        }
    }
}
