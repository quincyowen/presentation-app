import Foundation

// Written by the Mac worker (pa17b-swift-timer-preset-validator).
public enum TimerPresetValidator {
    public static func problems(name: String, minutes: Int, mode: String, existing: [String]) -> [String] {
        var problems: [String] = []
        
        // Check name
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            problems.append("Name is required")
        } else {
            // Check if name already exists (case insensitive, ignoring whitespace)
            if existing.contains { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == trimmedName.lowercased() } {
                problems.append("A timer named \"\(trimmedName)\" already exists")
            }
        }
        
        // Check minutes
        if minutes < 1 || minutes > 600 {
            problems.append("Minutes must be from 1 to 600")
        }
        
        // Check mode
        let trimmedMode = mode.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let validModes = ["countdown", "elapsed", "untiltime"]
        if !validModes.contains(trimmedMode) {
            problems.append("Unknown mode: \(mode.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
        
        return problems
    }
}
