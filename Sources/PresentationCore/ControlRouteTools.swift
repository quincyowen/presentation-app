import Foundation

public enum BuildUnavailable: Error, Equatable {
    case message(String)
    public var text: String {
        switch self {
        case .message(let value): return value
        }
    }
}

/// POST /v1/build/lyric-rules. Checks the arguments, then parses the rules file with LyricRulesParser.
public enum BuildLyricRulesTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        let song = (args["song"]?.string ?? args["item"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !song.isEmpty, song.count <= 200 else {
            return .failure(MCPToolError(message: "song must name a song or item"))
        }
        let rulesText = args["rules"]?.string ?? LyricRulesWriter.render(LyricRules())
        let rules = LyricRulesParser.parse(rulesText)
        guard (1...8).contains(rules.linesPerSlide) else {
            return .failure(MCPToolError(message: "lines_per_slide must be from 1 to 8"))
        }
        return .success([
            APIRequest(method: "POST", path: "/v1/build/lyric-rules", body: [
                "song": .string(song),
                "rules": .string(rulesText),
            ]),
        ])
    }
}

/// POST /v1/sources/planning-center/import. Offline JSON only. No sign-in and no network call.
public enum PlanningCenterImportTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        let path = args["path"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let plan = args["plan"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if path.isEmpty && plan.isEmpty && args["fixture"] == nil {
            return .failure(MCPToolError(message: "Give a path, a plan name, or a fixture"))
        }
        if !path.isEmpty && path.contains("..") {
            return .failure(MCPToolError(message: "path cannot contain .."))
        }
        var body: [String: JSONValue] = ["offline": .bool(true)]
        if !path.isEmpty { body["path"] = .string(path) }
        if !plan.isEmpty { body["plan"] = .string(plan) }
        if let fixture = args["fixture"] { body["fixture"] = fixture }
        return .success([
            APIRequest(method: "POST", path: "/v1/sources/planning-center/import", body: .object(body)),
        ])
    }
}

/// POST /v1/outputs/{id}/route. Cleans an AirPlay receiver assignment.
public enum OutputRouteTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        guard let output = args["output"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              let uuid = UUID(uuidString: output) else {
            return .failure(MCPToolError(message: "output must be an output id"))
        }
        guard let config = AirPlayConfigCleaner.clean(args) else {
            return .failure(MCPToolError(message: "receiver is required"))
        }
        return .success([
            APIRequest(method: "POST", path: "/v1/outputs/\(uuid.uuidString)/route", body: [
                "receiver": .string(config.receiverID),
                "name": .string(config.name),
                "resolution": .string(config.resolution),
                "frame_rate": .number(Double(config.frameRate)),
            ]),
        ])
    }
}

/// POST /v1/outputs/{id}/layers. Keeps only known visual layers.
public enum OutputLayersTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        guard let output = args["output"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              let uuid = UUID(uuidString: output) else {
            return .failure(MCPToolError(message: "output must be an output id"))
        }
        let names = args["layers"]?.array?.compactMap(\.string) ?? []
        guard !names.isEmpty, names.count <= 12 else {
            return .failure(MCPToolError(message: "layers must list from 1 to 12 layer names"))
        }
        var clean: [String] = []
        for name in names {
            guard let kind = LayerKind(apiName: name), kind.isVisual, kind != .mask else {
                return .failure(MCPToolError(message: "unknown layer \(name)"))
            }
            if !clean.contains(kind.rawValue) { clean.append(kind.rawValue) }
        }
        return .success([
            APIRequest(method: "POST", path: "/v1/outputs/\(uuid.uuidString)/layers", body: [
                "layers": .array(clean.map { .string($0) }),
            ]),
        ])
    }
}

public enum PlanningCenterImport {
    /// Builds a service from an offline Planning Center shaped payload or our own bundle JSON.
    /// Credentials are ignored. Nothing is fetched from the network.
    public static func load(body: [String: Any], linesPerSlide: Int, library: LibraryLayout?) throws -> PlanningBundle.Loaded {
        if let path = body["path"] as? String, !path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard let url = SafePath.importFile(path) else {
                throw PluginError.unavailable("Import a .json file from your home folder, a temporary folder, or an external drive.")
            }
            return try PlanningBundle.load(data: Data(contentsOf: url), linesPerSlide: linesPerSlide, library: library)
        }
        let payload = body["fixture"] as? [String: Any] ?? offlineFixture(plan: body["plan"] as? String)
        let data: Data
        if payload["plans"] != nil || payload["songs"] != nil {
            data = try JSONSerialization.data(withJSONObject: payload)
        } else {
            let title = payload["title"] as? String ?? body["plan"] as? String ?? "Planning Center"
            let bundle = PlanningCenterAPI.bundle(planTitle: title, itemsPayload: payload, included: payload["included"] as? [[String: Any]] ?? [])
            data = try JSONSerialization.data(withJSONObject: bundle)
        }
        return try PlanningBundle.load(data: data, linesPerSlide: linesPerSlide, library: library)
    }

    /// Public-domain Amazing Grace, used when there is no fixture and no Planning Center sign-in.
    public static func offlineFixture(plan: String?) -> [String: Any] {
        let title = plan?.trimmingCharacters(in: .whitespacesAndNewlines)
        let planTitle = (title?.isEmpty == false ? title! : "Offline Planning Center")
        return [
            "schema_version": "0.2.0",
            "organization": ["name": "Planning Center"],
            "songs": [[
                "id": "pco-amazing-grace",
                "title": "Amazing Grace",
                "arrangements": [[
                    "id": "pco-amazing-grace-default",
                    "name": "Offline",
                    "chart_format": "pco_inline",
                    "chart_text": DemoContent.amazingGrace.lyrics,
                ]],
            ]],
            "plans": [[
                "id": "pco-offline-plan",
                "title": planTitle,
                "items": [[
                    "id": "pco-item-grace",
                    "type": "song",
                    "title": "Amazing Grace",
                    "song_id": "pco-amazing-grace",
                    "arrangement_id": "pco-amazing-grace-default",
                    "position": 1,
                ]],
            ]],
        ]
    }
}

public enum GradientFill {
    public static func mix(top: RGBAColor, bottom: RGBAColor, t: Double) -> RGBAColor {
        let clamped = min(1, max(0, t))
        return RGBAColor(
            r: top.r + (bottom.r - top.r) * clamped,
            g: top.g + (bottom.g - top.g) * clamped,
            b: top.b + (bottom.b - top.b) * clamped,
            a: top.a + (bottom.a - top.a) * clamped
        )
    }
}

public enum MediaBin {
    public static func kind(for path: String) -> String {
        let ext = (path as NSString).pathExtension.lowercased()
        if ["mp4", "mov", "m4v"].contains(ext) { return "video" }
        return "image"
    }

    /// Video used as a background or a slide never opens the speakers.
    public static let videosAreMuted = true
}
