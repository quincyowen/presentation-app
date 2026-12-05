import Foundation

// Written by the PC worker (pa11-swift-set-output-look).
public enum SetOutputLookTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        guard let output = args["output"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              let uuid = UUID(uuidString: output) else {
            return .failure(MCPToolError(message: "output must be an output id"))
        }
        
        let look = (args["look"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Audience").prefix(60)
        
        return .success([
            APIRequest(method: "POST", path: "/v1/outputs/\(uuid.uuidString.uppercased())/preset", body: ["name": .string(String(look))])
        ])
    }
}
