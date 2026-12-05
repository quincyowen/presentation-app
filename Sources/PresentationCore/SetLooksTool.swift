import Foundation

// Written by the PC worker (pa11-swift-set-looks-batch).
public enum SetLooksTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        guard let looksArray = args["looks"]?.array, !looksArray.isEmpty else {
            return .failure(MCPToolError(message: "looks must list at least one output"))
        }
        
        if looksArray.count > 16 {
            return .failure(MCPToolError(message: "looks can list at most 16 outputs"))
        }
        
        var requests: [APIRequest] = []
        
        for (index, entry) in looksArray.enumerated() {
            guard let entryObject = entry.object else {
                return .failure(MCPToolError(message: "looks[\(index)]: output must be an output id"))
            }
            
            guard let output = entryObject["output"]?.string?.trimmingCharacters(in: .whitespaces), let uuid = UUID(uuidString: output) else {
                return .failure(MCPToolError(message: "looks[\(index)]: output must be an output id"))
            }
            
            let look = (entryObject["look"]?.string?.trimmingCharacters(in: .whitespaces) ?? "Audience").prefix(60)
            
            requests.append(APIRequest(method: "POST", path: "/v1/outputs/\(uuid.uuidString)/preset", body: ["name": .string(String(look))]))
        }
        
        return .success(requests)
    }
}
