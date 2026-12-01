import Foundation

// Written by the PC worker (pa8-swift-message-fields).
public enum MessageFields {
    public static func clean(_ value: Any?) -> [String: String] {
        guard let fields = value as? [String: Any] else {
            return [:]
        }
        
        var cleanedFields: [String: String] = [:]
        
        for (key, fieldValue) in fields {
            let trimmedKey = key.trimmingCharacters(in: .whitespaces)
            guard !trimmedKey.isEmpty else {
                continue
            }
            
            if let stringValue = fieldValue as? String {
                cleanedFields[trimmedKey] = stringValue
            } else if let intValue = fieldValue as? Int {
                cleanedFields[trimmedKey] = String(intValue)
            }
        }
        
        return cleanedFields
    }
}
