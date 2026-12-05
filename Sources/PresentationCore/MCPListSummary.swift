import Foundation

// Written by the Mac worker (pa17b-swift-mcp-list-summary).
public enum MCPListSummary {
    public static func text(noun: String, names: [String], limit: Int) -> String {
        // Clean the names by trimming whitespace and filtering out empty strings
        let cleaned = names.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                           .filter { !$0.isEmpty }
        
        // If no names remain after cleaning, return "No <noun>s"
        guard !cleaned.isEmpty else {
            return "No \(noun)s"
        }
        
        // Calculate the actual limit (minimum 1)
        let lim = max(limit, 1)
        
        // If there's only one name, return "1 <noun>: <name>"
        if cleaned.count == 1 {
            return "1 \(noun): \(cleaned[0])"
        }
        
        // For multiple names, format as "<n> <noun>s: " + first lim names joined by ", "
        // If there are more than lim names, add " and <n - lim> more"
        let shown = cleaned.prefix(lim).joined(separator: ", ")
        let remainingCount = cleaned.count - lim
        
        if remainingCount > 0 {
            return "\(cleaned.count) \(noun)s: \(shown) and \(remainingCount) more"
        } else {
            return "\(cleaned.count) \(noun)s: \(shown)"
        }
    }
}
