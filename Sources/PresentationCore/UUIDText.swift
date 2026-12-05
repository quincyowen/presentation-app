import Foundation

// Written by the PC worker (pa11-swift-uuid-text).
public enum UUIDText {
    public static func parse(_ text: String?) -> String? {
        guard let trimmedText = text?.trimmingCharacters(in: .whitespacesAndNewlines), let uuid = UUID(uuidString: trimmedText) else {
            return nil
        }
        return uuid.uuidString.uppercased()
    }
}
