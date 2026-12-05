import Foundation

// Assembled from the Mac worker's LyricRulesArguments and LyricRulesRequest (pa13).
public enum ApplyLyricRulesTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        let path: String
        switch LyricRulesArguments.path(args["rules_file"]) {
        case .success(let value): path = value
        case .failure(let error): return .failure(error)
        }
        let item: Int?
        switch LyricRulesArguments.item(args["item"]) {
        case .success(let value): item = value
        case .failure(let error): return .failure(error)
        }
        return .success([LyricRulesRequest.make(path: path, item: item)])
    }
}
