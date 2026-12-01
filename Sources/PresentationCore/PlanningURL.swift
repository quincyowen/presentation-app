import Foundation

// Written by the PC worker (pa8-swift-planning-url).
public enum PlanningURL {
    public static func isValid(_ text: String) -> Bool {
        let trimmedText = text.trimmingCharacters(in: .whitespaces)
        guard let url = URL(string: trimmedText) else {
            return false
        }
        let scheme = url.scheme?.lowercased() ?? ""
        guard scheme == "http" || scheme == "https" else {
            return false
        }
        guard let host = url.host, !host.isEmpty else {
            return false
        }
        return true
    }
}
