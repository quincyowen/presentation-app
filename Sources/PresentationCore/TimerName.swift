import Foundation

// Written by the PC worker (pa6-swift-timer-name).
public enum TimerName {
    public static func clean(_ name: String?) -> String {
        guard let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmedName.isEmpty else {
            return "Timer"
        }
        return String(trimmedName.prefix(40))
    }
}
