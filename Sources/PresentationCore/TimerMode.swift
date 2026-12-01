import Foundation

// Written by the PC worker (pa9-swift-timer-mode).
public enum TimerMode {
    public static func clean(_ mode: String?) -> String {
        let text = (mode ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        
        switch text {
        case "elapsed", "up", "countup":
            return "elapsed"
        case "until":
            return "until"
        default:
            return "countdown"
        }
    }
}
