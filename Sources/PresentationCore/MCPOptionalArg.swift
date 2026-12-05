import Foundation

// Written by the Mac worker (pa16-swift-mcp-optional-arg).
public enum MCPOptionalArg {
    public static func int(_ args: [String: JSONValue], _ key: String, min: Int, max: Int, defaultValue: Int) -> Result<Int, MCPToolError> {
        guard let value = args[key] else { return .success(defaultValue) }
        if case .null = value { return .success(defaultValue) }
        guard let n = value.int, n >= min, n <= max else { return .failure(MCPToolError(message: "\(key) must be a whole number from \(min) to \(max)")) }
        return .success(n)
    }

    public static func bool(_ args: [String: JSONValue], _ key: String, defaultValue: Bool) -> Result<Bool, MCPToolError> {
        guard let value = args[key] else { return .success(defaultValue) }
        if case .null = value { return .success(defaultValue) }
        guard let b = value.bool else { return .failure(MCPToolError(message: "\(key) must be true or false")) }
        return .success(b)
    }
}
