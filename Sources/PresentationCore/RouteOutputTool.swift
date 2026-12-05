import Foundation

// Written by the PC worker (pa11-swift-route-output).
public enum RouteOutputTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        let output = (args["output"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let uuid = UUID(uuidString: output) else {
            return .failure(MCPToolError(message: "output must be an output id"))
        }
        
        let display = (args["display"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let source = (args["ndi_source"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let groups = (args["ndi_groups"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard display.isEmpty != source.isEmpty else {
            return .failure(MCPToolError(message: "give either display or ndi_source"))
        }
        
        var body: [String: JSONValue]
        if !display.isEmpty {
            body = ["displayUUID": .string(display)]
        } else {
            body = ["ndiSourceName": .string(source)]
            if !groups.isEmpty {
                body["ndiGroups"] = .string(groups)
            }
        }
        
        return .success([APIRequest(method: "POST", path: "/v1/outputs/" + uuid.uuidString + "/route", body: .object(body))])
    }
}
