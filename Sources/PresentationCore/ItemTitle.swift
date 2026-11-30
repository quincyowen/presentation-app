import Foundation

// Written by the PC worker (pa7-swift-item-title).
public enum ItemTitle {
    public static func clean(_ title: String?) -> String {
        if let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmedTitle.isEmpty {
            return String(trimmedTitle.prefix(60))
        } else {
            return "Item"
        }
    }
}
