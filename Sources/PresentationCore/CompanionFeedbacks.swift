import Foundation

// Written by the Mac worker (pa16-swift-companion-feedbacks).
public enum CompanionFeedbacks {
    public static func isActive(feedback: String, options: [String: String], live: JSONValue?) -> Bool {
        // Rule 1: f = feedback trimmed and lowercased
        let f = feedback.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        // Rule 1: Option values are trimmed (a missing option counts as "")
        func opt(_ key: String) -> String {
            return (options[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        // Helper function to check if array contains a string value
        func has(_ key: String, _ value: String) -> Bool {
            guard !value.isEmpty else { return false }
            return (live?[key]?.array ?? []).contains { $0.string == value }
        }
        
        // Rule 3: Any other feedback, or live nil, or a missing key -> false
        guard let live = live else { return false }
        
        switch f {
        case "layer_active":
            return has("layers", opt("layer"))
        case "cue_running":
            return has("runningCues", opt("id"))
        case "item_live":
            return (live["itemID"]?.string ?? "") == opt("id")
        case "timer_overrun":
            return has("overrunTimers", opt("name"))
        default:
            return false
        }
    }
}
