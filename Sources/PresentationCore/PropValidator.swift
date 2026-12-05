import Foundation

// Written by the Mac worker (pa17b-swift-prop-validator).
public enum PropValidator {
    public static func problems(name: String, kind: String, autoHideSeconds: Int?, existing: [String]) -> [String] {
        var problems: [String] = []
        
        // Check name
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        if trimmedName.isEmpty {
            problems.append("Name is required")
        } else if trimmedName.count > 40 {
            problems.append("Name must be 40 characters or fewer")
        } else {
            // Check for existing names (case insensitive)
            let trimmedExistingNames = existing.map { $0.trimmingCharacters(in: .whitespaces) }
            if trimmedExistingNames.contains(where: { $0.lowercased() == trimmedName.lowercased() }) {
                problems.append("A Prop named \"\(trimmedName)\" already exists")
            }
        }
        
        // Check kind
        let trimmedKind = kind.trimmingCharacters(in: .whitespaces).lowercased()
        if !["logo", "text", "countdown", "alert"].contains(trimmedKind) {
            problems.append("Unknown kind: \(trimmedKind)")
        }
        
        // Check autoHideSeconds
        if let autoHide = autoHideSeconds {
            if autoHide < 1 || autoHide > 3600 {
                problems.append("Auto-hide must be from 1 to 3600 seconds")
            }
        }
        
        return problems
    }
}
