import Foundation

// Written by the PC worker (pa11-swift-route-layers).
public enum RouteLayersTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        let output = (args["output"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let uuid = UUID(uuidString: output) else {
            return .failure(MCPToolError(message: "output must be an output id"))
        }
        
        guard let names = args["layers"]?.array, !names.isEmpty else {
            return .failure(MCPToolError(message: "layers must list at least one layer"))
        }
        
        var kinds: [LayerKind] = []
        for entry in names {
            let text = entry.string ?? ""
            guard let kind = LayerKind(apiName: text) else {
                return .failure(MCPToolError(message: "unknown layer '" + text + "'"))
            }
            if !kinds.contains(kind) {
                kinds.append(kind)
            }
        }
        
        let order = Array(LayerKind.allCases)
        kinds.sort { (order.firstIndex(of: $0) ?? 0) < (order.firstIndex(of: $1) ?? 0) }
        
        return .success([
            APIRequest(
                method: "POST",
                path: "/v1/outputs/" + uuid.uuidString + "/layers",
                body: .object(["layers": .array(kinds.map { .string($0.rawValue) })])
            )
        ])
    }
}
