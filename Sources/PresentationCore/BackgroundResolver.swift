import Foundation

/// What the background layer shows right now, decided in one place so the strip, the Live preview, the
/// audience window and every output all agree. The layer is a color or the operator's own image or video.
public struct LiveBackground: Equatable {
    public enum Source: Equatable {
        /// The layer is cleared.
        case none
        /// A plain color (gradient). "black" is built in.
        case color(id: String)
        /// An image or video file.
        case media(path: String, isVideo: Bool)
    }

    public var source: Source
    /// Gradient of the live color. For media it is the active color, shown only if the file can't be drawn.
    public var top: RGBAColor
    public var bottom: RGBAColor

    public init(source: Source, top: RGBAColor, bottom: RGBAColor) {
        self.source = source
        self.top = top
        self.bottom = bottom
    }

    public var mediaPath: String? {
        if case .media(let path, _) = source { return path }
        return nil
    }

    public var isVideo: Bool {
        if case .media(_, let video) = source { return video }
        return false
    }

    /// The tile id in the Background / Media strip that stands for this background, or nil when cleared.
    public func tileID(mediaItemID: (String) -> String?) -> String? {
        switch source {
        case .none: return nil
        case .color(let id): return "color:\(id)"
        case .media(let path, _): return mediaItemID(path).map { "media:\($0)" }
        }
    }
}

public enum BackgroundResolver {
    public static let blackID = "black"
    public static let black = GradientBackground(id: blackID, name: "Black", top: .black, bottom: .black)

    /// The catalog's colors with a built-in Black first.
    public static func colors(in catalog: SongCatalog) -> [GradientBackground] {
        [black] + catalog.backgrounds.filter { $0.id != blackID }
    }

    private static func gradient(_ id: String, in catalog: SongCatalog) -> GradientBackground? {
        colors(in: catalog).first { $0.id == id }
    }

    /// Order of precedence: cleared, then an image or video assigned to this slide, then one assigned to this
    /// item, then the background picked in the strip, then the catalog's active color.
    public static func resolve(
        catalog: SongCatalog,
        itemIndex: Int?,
        slideID: String?,
        cleared: Bool,
        fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) -> LiveBackground {
        let active = catalog.activeBackground ?? black
        func make(_ source: LiveBackground.Source, _ color: GradientBackground? = nil) -> LiveBackground {
            let g = color ?? active
            return LiveBackground(source: source, top: g.top, bottom: g.bottom)
        }
        if cleared { return make(.none) }
        if let slideID, let path = catalog.slideMedia?[slideID], fileExists(path) {
            return make(.media(path: path, isVideo: MediaKind.isVideo(path)))
        }
        if let itemIndex, catalog.order.indices.contains(itemIndex), let path = catalog.order[itemIndex].mediaPath, fileExists(path) {
            return make(.media(path: path, isVideo: MediaKind.isVideo(path)))
        }
        if let chosen = catalog.liveBackground {
            switch chosen.kind {
            case .color:
                if let g = gradient(chosen.id, in: catalog) { return make(.color(id: g.id), g) }
            case .media:
                if let path = chosen.mediaPath, fileExists(path) {
                    return make(.media(path: path, isVideo: MediaKind.isVideo(path)))
                }
            }
        }
        return make(.color(id: active.id), active)
    }

    /// The catalog after picking a tile, or nil for an id it does not know. A background picked for the whole
    /// service replaces what the live slide and item carried.
    public static func choosing(
        tileID: String,
        catalog: SongCatalog,
        itemIndex: Int?,
        slideID: String?,
        mediaPath: (String) -> String?
    ) -> SongCatalog? {
        var next = catalog
        let parts = tileID.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return nil }
        let id = parts[1]
        switch parts[0] {
        case "color":
            guard let g = gradient(id, in: catalog) else { return nil }
            if g.id != blackID { next.activeBackgroundID = g.id }
            next.liveBackground = LiveBackgroundChoice(kind: .color, id: g.id)
        case "media":
            guard let path = mediaPath(id) else { return nil }
            next.liveBackground = LiveBackgroundChoice(kind: .media, id: id, mediaPath: path)
        default:
            return nil
        }
        if let slideID { next.slideMedia?[slideID] = nil }
        if let itemIndex, next.order.indices.contains(itemIndex) { next.order[itemIndex].mediaPath = nil }
        return next
    }
}
