import Foundation

// Written by the Mac worker (pa13-swift-lyric-rules-arguments).
public enum LyricRulesArguments {
    /// The rules file path from the tool arguments, or the error to return.
    public static func path(_ value: JSONValue?) -> Result<String, MCPToolError> {
        let path = (value?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if path.isEmpty {
            return .failure(MCPToolError(message: "rules_file is required"))
        }
        if path.contains("..") {
            return .failure(MCPToolError(message: "rules_file must not contain '..'"))
        }
        return .success(path)
    }

    /// The optional slide item index (nil when it was not given), or the error to return.
    public static func item(_ value: JSONValue?) -> Result<Int?, MCPToolError> {
        guard let value = value else {
            return .success(nil)
        }
        guard let number = value.int, number >= 0 else {
            return .failure(MCPToolError(message: "item must be 0 or more"))
        }
        return .success(number)
    }
}
