import Foundation

// Written by the PC worker (pa11-swift-airplay-status-text).
public enum AirPlayStatusText {
    public static func label(state: String, receiver: String) -> String {
        let name = receiver.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            return "No AirPlay receiver"
        }
        
        let trimmedState = state.trimmingCharacters(in: .whitespaces).lowercased()
        
        switch trimmedState {
        case "connecting":
            return "Connecting to \(name)"
        case "connected":
            return "\(name) (AirPlay)"
        case "lost":
            return "\(name) lost"
        default:
            return "\(name) idle"
        }
    }
}
