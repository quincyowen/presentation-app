import Foundation

/// One call to the local /v1 control API. High-level MCP tools and the Remote client build these.
public struct APIRequest: Equatable {
    public var method: String
    public var path: String
    public var body: JSONValue?

    public init(method: String, path: String, body: JSONValue? = nil) {
        self.method = method
        self.path = path
        self.body = body
    }
}

public struct MCPToolError: Error, Equatable {
    public var message: String
    public init(message: String) { self.message = message }
}
