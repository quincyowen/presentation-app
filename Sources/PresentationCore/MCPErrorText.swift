import Foundation

// Written by the Mac worker (pa17b-swift-mcp-error-text).
public enum MCPErrorText {
    public static func fromProblems(_ problems: [String]) -> String {
        // Clean and filter problems
        let cleaned = problems.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let nonEmpty = cleaned.filter { !$0.isEmpty }
        
        if nonEmpty.isEmpty {
            return "OK"
        } else if nonEmpty.count == 1 {
            return "Error: \(nonEmpty[0])"
        } else {
            let count = nonEmpty.count
            let problemsList = nonEmpty.map { "- \($0)" }.joined(separator: "\n")
            return "\(count) problems:\n\(problemsList)"
        }
    }

    public static func fromStatus(_ code: Int, message: String) -> String {
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        
        switch code {
        case 200...299:
            return "OK"
        case 401, 403:
            return "Not allowed: pair this device again"
        case 404:
            if trimmedMessage.isEmpty {
                return "Not found"
            } else {
                return "Not found: \(trimmedMessage)"
            }
        case 429:
            return "Too many requests: wait a moment"
        case 500...599:
            if trimmedMessage.isEmpty {
                return "The app had a problem (\(code))"
            } else {
                return "The app had a problem (\(code)): \(trimmedMessage)"
            }
        default:
            if trimmedMessage.isEmpty {
                return "Request failed (\(code))"
            } else {
                return "Request failed (\(code)): \(trimmedMessage)"
            }
        }
    }
}
