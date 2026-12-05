import Foundation

// Written by the Mac worker (pa17b-swift-macro-validator).
public enum MacroValidator {
    public static func problems(name: String, steps: [(action: String, delay: Double)]) -> [String] {
        var problems: [String] = []
        
        // Check if name is empty
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            problems.append("Name is required")
        }
        
        // Check if steps is empty
        if steps.isEmpty {
            problems.append("Add at least one step")
        }
        
        // Check each step
        for (index, step) in steps.enumerated() {
            let stepNumber = index + 1
            let action = step.action
            let delay = step.delay
            
            // Check if action is empty
            if action.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                problems.append("Step \(stepNumber) has no action")
            }
            // Check if delay is negative
            else if delay < 0 {
                problems.append("Step \(stepNumber) has a negative delay")
            }
            // Check if delay is more than an hour (3600 seconds)
            else if delay > 3600 {
                problems.append("Step \(stepNumber) waits more than an hour")
            }
        }
        
        return problems
    }
}
