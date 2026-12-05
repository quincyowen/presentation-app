import Foundation

// Written by the PC worker (pa11-swift-handoff-policy).
public enum HandoffPolicy: String, Equatable {
    case off, ask, auto
}

public enum HandoffPolicyText {
    public static func parse(_ text: String?) -> HandoffPolicy {
        let trimmedText = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        switch trimmedText {
        case "off", "never", "manual", "no", "0":
            return .off
        case "auto", "automatic", "on", "yes", "1":
            return .auto
        default:
            return .ask
        }
    }
}
