import Foundation

// Written by the Mac worker (pa16-swift-mcp-required-arg).
public enum MCPRequiredArg {
    public static func string(_ args: [String: JSONValue], _ key: String) -> Result<String, MCPToolError> {
        let s = (args[key]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return .failure(MCPToolError(message: "\(key) is required")) }
        return .success(s)
    }
}
