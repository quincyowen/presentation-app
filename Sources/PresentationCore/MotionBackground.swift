import Foundation

/// A generated or looping-video background. Colors and speed are stored with the choice so nothing large is checked in.
public struct MotionChoice: Codable, Equatable {
    public var look: String
    public var primary: RGBAColor
    public var secondary: RGBAColor
    /// 0.25 is slow, 1 is natural, 2 is brisk.
    public var speed: Double
    /// Local video file. Playback is always muted. Nil means a generated look.
    public var videoPath: String?

    public init(look: String, primary: RGBAColor, secondary: RGBAColor, speed: Double, videoPath: String? = nil) {
        self.look = look
        self.primary = primary
        self.secondary = secondary
        self.speed = speed
        self.videoPath = videoPath
    }

    public func clamped() -> MotionChoice {
        var copy = self
        copy.look = MotionLibrary.known(copy.look) ?? MotionLibrary.defaultLook
        copy.speed = min(2, max(0.25, speed))
        if let path = videoPath?.trimmingCharacters(in: .whitespacesAndNewlines), !path.isEmpty {
            copy.videoPath = MotionVideoPath.allowed(path)
        } else {
            copy.videoPath = nil
        }
        return copy
    }
}

public struct MotionLookInfo: Equatable, Identifiable {
    public var id: String
    public var name: String
    public var detail: String
    public var primary: RGBAColor
    public var secondary: RGBAColor

    public func choice(speed: Double = 1) -> MotionChoice {
        MotionChoice(look: id, primary: primary, secondary: secondary, speed: speed)
    }
}

public enum MotionLibrary {
    public static let defaultLook = "drift"
    public static let crossfadeSeconds = 0.7

    public static let looks: [MotionLookInfo] = [
        MotionLookInfo(id: "drift", name: "Drift", detail: "Slow gradient", primary: RGBAColor(r: 0.08, g: 0.14, b: 0.28, a: 1), secondary: RGBAColor(r: 0.03, g: 0.04, b: 0.08, a: 1)),
        MotionLookInfo(id: "bokeh", name: "Bokeh", detail: "Soft lights", primary: RGBAColor(r: 0.10, g: 0.12, b: 0.20, a: 1), secondary: RGBAColor(r: 0.85, g: 0.72, b: 0.45, a: 1)),
        MotionLookInfo(id: "rays", name: "Rays", detail: "Light shafts", primary: RGBAColor(r: 0.12, g: 0.10, b: 0.16, a: 1), secondary: RGBAColor(r: 0.95, g: 0.84, b: 0.62, a: 1)),
        MotionLookInfo(id: "particles", name: "Particles", detail: "Rising motes", primary: RGBAColor(r: 0.05, g: 0.07, b: 0.12, a: 1), secondary: RGBAColor(r: 0.92, g: 0.88, b: 0.78, a: 1)),
        MotionLookInfo(id: "aurora", name: "Aurora", detail: "Soft curtains", primary: RGBAColor(r: 0.03, g: 0.08, b: 0.14, a: 1), secondary: RGBAColor(r: 0.25, g: 0.72, b: 0.62, a: 1)),
        MotionLookInfo(id: "waves", name: "Waves", detail: "Subtle bands", primary: RGBAColor(r: 0.04, g: 0.10, b: 0.18, a: 1), secondary: RGBAColor(r: 0.20, g: 0.38, b: 0.55, a: 1)),
        MotionLookInfo(id: "linen", name: "Linen", detail: "Dark texture", primary: RGBAColor(r: 0.07, g: 0.07, b: 0.08, a: 1), secondary: RGBAColor(r: 0.16, g: 0.15, b: 0.14, a: 1)),
        MotionLookInfo(id: "embers", name: "Embers", detail: "Warm glow", primary: RGBAColor(r: 0.10, g: 0.04, b: 0.03, a: 1), secondary: RGBAColor(r: 0.72, g: 0.32, b: 0.12, a: 1)),
    ]

    public static func known(_ raw: String?) -> String? {
        let folded = raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        return looks.first { $0.id == folded }?.id
    }

    public static func info(_ id: String) -> MotionLookInfo {
        looks.first { $0.id == id } ?? looks[0]
    }

    public static var defaultChoice: MotionChoice { info(defaultLook).choice() }

    public static func listJSON() -> [[String: Any]] {
        looks.map {
            [
                "id": $0.id,
                "name": $0.name,
                "detail": $0.detail,
                "primary": ["r": $0.primary.r, "g": $0.primary.g, "b": $0.primary.b, "a": $0.primary.a],
                "secondary": ["r": $0.secondary.r, "g": $0.secondary.g, "b": $0.secondary.b, "a": $0.secondary.a],
            ]
        }
    }
}

public enum MotionCrossfade {
    public static func mix(elapsed: Double, duration: Double = MotionLibrary.crossfadeSeconds) -> Double {
        guard duration > 0 else { return 1 }
        return min(1, max(0, elapsed / duration))
    }
}

public enum MotionVideoPath {
    public static func allowed(_ path: String) -> String? {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let url = URL(fileURLWithPath: trimmed).standardizedFileURL
        let ext = url.pathExtension.lowercased()
        guard ["mp4", "mov", "m4v"].contains(ext) else { return nil }
        let resolved = url.resolvingSymlinksInPath()
        guard SafePath.allowedRoot(resolved) else { return nil }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: resolved.path, isDirectory: &isDirectory), !isDirectory.boolValue else { return nil }
        return resolved.path
    }
}

public enum MotionResolver {
    /// Item, then the song that item points at, then the service default, then Drift.
    public static func current(catalog: SongCatalog, itemIndex: Int?) -> MotionChoice {
        let item = itemIndex.flatMap { catalog.order.indices.contains($0) ? catalog.order[$0] : nil }
        if let choice = item?.motion { return choice.clamped() }
        if let songID = item?.songID, let song = catalog.songs.first(where: { $0.id == songID }), let choice = song.motion {
            return choice.clamped()
        }
        if let choice = catalog.motionDefault { return choice.clamped() }
        return MotionLibrary.defaultChoice
    }

    /// Writes a choice onto the service, one item, or one song. A nil choice clears that override.
    public static func apply(choice: MotionChoice?, scope: String, id: String?, catalog: inout SongCatalog) -> Bool {
        switch scope.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "service", "default", "":
            catalog.motionDefault = choice?.clamped()
            return true
        case "item":
            guard let id, let index = catalog.order.firstIndex(where: { $0.id == id }) else { return false }
            catalog.order[index].motion = choice?.clamped()
            return true
        case "song":
            guard let id, let index = catalog.songs.firstIndex(where: { $0.id == id || $0.title.caseInsensitiveCompare(id) == .orderedSame }) else { return false }
            catalog.songs[index].motion = choice?.clamped()
            return true
        default:
            return false
        }
    }
}

public enum MotionTool {
    public static func listRequest() -> APIRequest {
        APIRequest(method: "GET", path: "/v1/motion")
    }

    public static func setRequest(_ args: [String: JSONValue]) -> Result<APIRequest, MCPToolError> {
        let scope = (args["scope"]?.string ?? "service").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard ["service", "item", "song", "default"].contains(scope) else {
            return .failure(MCPToolError(message: "scope must be service, item, or song"))
        }
        if scope == "item" || scope == "song" {
            let id = args["id"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !id.isEmpty else { return .failure(MCPToolError(message: "id is required for that scope")) }
        }
        let clearing = args["clear"]?.bool == true || (args["look"]?.string ?? "").lowercased() == "none"
        var body: [String: JSONValue] = ["scope": .string(scope == "default" ? "service" : scope)]
        if let id = args["id"]?.string { body["id"] = .string(id) }
        if clearing {
            body["clear"] = .bool(true)
        } else {
            let look = MotionLibrary.known(args["look"]?.string) ?? MotionLibrary.defaultLook
            let info = MotionLibrary.info(look)
            let primary = color(args["primary"]) ?? info.primary
            let secondary = color(args["secondary"]) ?? info.secondary
            let speed = min(2, max(0.25, args["speed"]?.double ?? 1))
            body["look"] = .string(look)
            body["speed"] = .number(speed)
            body["primary"] = rgba(primary)
            body["secondary"] = rgba(secondary)
            if let path = args["videoPath"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !path.isEmpty {
                guard MotionVideoPath.allowed(path) != nil else {
                    return .failure(MCPToolError(message: "videoPath must be a local mp4, mov, or m4v"))
                }
                body["videoPath"] = .string(path)
            }
        }
        return .success(APIRequest(method: "POST", path: "/v1/motion", body: .object(body)))
    }

    public static func choice(from body: [String: Any]) -> MotionChoice? {
        if (body["clear"] as? Bool) == true { return nil }
        if ((body["look"] as? String) ?? "").lowercased() == "none" { return nil }
        let look = MotionLibrary.known(body["look"] as? String) ?? MotionLibrary.defaultLook
        let info = MotionLibrary.info(look)
        let speed = min(2, max(0.25, (body["speed"] as? Double) ?? (body["speed"] as? Int).map(Double.init) ?? 1))
        let video = (body["videoPath"] as? String).flatMap { MotionVideoPath.allowed($0) }
        return MotionChoice(
            look: look,
            primary: rgba(body["primary"]) ?? info.primary,
            secondary: rgba(body["secondary"]) ?? info.secondary,
            speed: speed,
            videoPath: video
        )
    }

    private static func color(_ value: JSONValue?) -> RGBAColor? {
        guard let object = value?.object else { return nil }
        return RGBAColor(
            r: object["r"]?.double ?? 0,
            g: object["g"]?.double ?? 0,
            b: object["b"]?.double ?? 0,
            a: object["a"]?.double ?? 1
        )
    }

    private static func rgba(_ color: RGBAColor) -> JSONValue {
        .object(["r": .number(color.r), "g": .number(color.g), "b": .number(color.b), "a": .number(color.a)])
    }

    private static func rgba(_ value: Any?) -> RGBAColor? {
        guard let object = value as? [String: Any] else { return nil }
        func num(_ key: String) -> Double? {
            if let value = object[key] as? Double { return value }
            if let value = object[key] as? Int { return Double(value) }
            return nil
        }
        guard let r = num("r"), let g = num("g"), let b = num("b") else { return nil }
        return RGBAColor(r: r, g: g, b: b, a: num("a") ?? 1)
    }
}
