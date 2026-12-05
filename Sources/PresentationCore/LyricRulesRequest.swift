import Foundation

// Written by the Mac worker (pa13-swift-lyric-rules-request).
public enum LyricRulesRequest {
    public static func make(path: String, item: Int?) -> APIRequest {
        var body: [String: JSONValue] = ["path": .string(path)]
        if let item = item {
            body["item"] = .number(Double(item))
        }
        return APIRequest(method: "POST", path: "/v1/build/lyric-rules", body: .object(body))
    }
}
