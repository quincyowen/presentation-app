import Foundation

/// GET /v1/media. Lists the bin, with an optional search and a type filter.
public enum ListMediaTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        var query: [String] = []
        if let text = args["query"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            guard let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
                return .failure(MCPToolError(message: "query could not be encoded"))
            }
            query.append("q=\(encoded)")
        }
        if let raw = args["kind"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty, raw.lowercased() != "all" {
            guard let kind = LibraryMediaKind(rawValue: raw.lowercased()) else {
                return .failure(MCPToolError(message: "kind must be image, video, or audio"))
            }
            query.append("kind=\(kind.rawValue)")
        }
        if let folder = args["folder"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !folder.isEmpty {
            query.append("folder=\(folder)")
        }
        if let playlist = args["playlist"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !playlist.isEmpty {
            query.append("playlist=\(playlist)")
        }
        let path = query.isEmpty ? "/v1/media" : "/v1/media?\(query.joined(separator: "&"))"
        return .success([APIRequest(method: "GET", path: path, body: nil)])
    }
}

/// POST /v1/media/import. Copies a file or a whole folder into the bin.
public enum ImportMediaTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        var paths: [String] = []
        if let one = args["path"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !one.isEmpty {
            paths.append(one)
        }
        for value in args["paths"]?.array ?? [] {
            if let path = value.string?.trimmingCharacters(in: .whitespacesAndNewlines), !path.isEmpty {
                paths.append(path)
            }
        }
        guard !paths.isEmpty else {
            return .failure(MCPToolError(message: "Give a file or folder path"))
        }
        for path in paths where path.contains("..") {
            return .failure(MCPToolError(message: "path cannot contain .."))
        }
        let role = args["role"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let role, role != "media", role != "logo" {
            return .failure(MCPToolError(message: "role must be media or logo"))
        }
        var body: [String: JSONValue] = ["paths": .array(paths.map { .string($0) })]
        if let role, !role.isEmpty { body["role"] = .string(role) }
        if let folder = args["folder"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !folder.isEmpty {
            body["folder"] = .string(folder)
        }
        return .success([APIRequest(method: "POST", path: "/v1/media/import", body: .object(body))])
    }
}

/// POST /v1/media/background. Puts an image or a muted video behind an item or a slide.
public enum SetBackgroundTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        guard let id = args["id"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty else {
            return .failure(MCPToolError(message: "id must name a media item"))
        }
        let slide = args["slide"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let item = args["item"]?.int
        if slide.isEmpty && item == nil {
            return .failure(MCPToolError(message: "Give an item index or a slide id"))
        }
        var body: [String: JSONValue] = ["id": .string(id)]
        if !slide.isEmpty { body["slide"] = .string(slide) }
        if let item { body["item"] = .number(Double(item)) }
        return .success([APIRequest(method: "POST", path: "/v1/media/background", body: .object(body))])
    }
}

/// POST /v1/logo/toggle. Shows or hides the active logo. One call flips it.
public enum ToggleLogoTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        _ = args
        return .success([APIRequest(method: "POST", path: "/v1/logo/toggle", body: .object([:]))])
    }
}
