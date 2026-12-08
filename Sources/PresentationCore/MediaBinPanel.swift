import Foundation

/// What kind of background a choice in the Media Bin is.
public enum BackgroundChoiceKind: String, Equatable, Sendable {
    case color
    case image
    case video
}

/// One tile in the Media Bin.
public struct MediaBinTile: Equatable, Identifiable {
    /// Prefixed so colors, motion looks and media never collide: "color:<id>", "motion:<id>", "media:<id>".
    public var id: String
    public var title: String
    public var kind: BackgroundChoiceKind
    public var isLive: Bool
    public var top: RGBAColor?
    public var bottom: RGBAColor?
    /// Image or thumbnail file for media tiles.
    public var thumbnailPath: String?
    /// Foreground media covers the slide text while it is live.
    public var behavior: MediaBehavior = .background

    /// The Media Bin item id for media tiles, nil for colors.
    public var mediaID: String? { id.hasPrefix("media:") ? String(id.dropFirst(6)) : nil }

    public init(id: String, title: String, kind: BackgroundChoiceKind, isLive: Bool, top: RGBAColor? = nil, bottom: RGBAColor? = nil, thumbnailPath: String? = nil) {
        self.id = id
        self.title = title
        self.kind = kind
        self.isLive = isLive
        self.top = top
        self.bottom = bottom
        self.thumbnailPath = thumbnailPath
    }

    public var kindLabel: String {
        switch kind {
        case .color: return "Color"
        case .image: return "Image"
        case .video: return "Video"
        }
    }
}

/// A media file from the media bin that can be a background.
public struct BackgroundMediaChoice: Equatable {
    public var id: String
    public var name: String
    public var path: String
    public var isVideo: Bool
    public var thumbnailPath: String?
    public var behavior: MediaBehavior

    public init(id: String, name: String, path: String, isVideo: Bool, thumbnailPath: String? = nil, behavior: MediaBehavior = .background) {
        self.behavior = behavior
        self.id = id
        self.name = name
        self.path = path
        self.isVideo = isVideo
        self.thumbnailPath = thumbnailPath
    }
}

/// What the background layer is showing right now.
public struct BackgroundLayerState: Equatable {
    public var cleared: Bool
    /// Path of the image or video background assigned to the live slide or item.
    public var mediaPath: String?
    public var mediaName: String?
    public var mediaIsVideo: Bool
    /// The operator picked a plain color background.
    public var colorName: String?
    public var colorID: String?

    public init(cleared: Bool, mediaPath: String? = nil, mediaName: String? = nil, mediaIsVideo: Bool = false, colorName: String? = nil, colorID: String? = nil) {
        self.cleared = cleared
        self.mediaPath = mediaPath
        self.mediaName = mediaName
        self.mediaIsVideo = mediaIsVideo
        self.colorName = colorName
        self.colorID = colorID
    }
}

/// One output layer and whether it is showing.
public struct OperatorLayerStatus: Equatable, Identifiable {
    public var id: String
    public var title: String
    public var detail: String
    public var isLive: Bool

    public init(id: String, title: String, detail: String, isLive: Bool) {
        self.id = id
        self.title = title
        self.detail = detail
        self.isLive = isLive
    }
}

public enum MediaBinPanel {
    /// "Background: <name>" for whatever is live, or "Background: None" when the layer is cleared.
    public static func liveLabel(_ state: BackgroundLayerState) -> String {
        "Background: " + liveName(state)
    }

    public static func liveName(_ state: BackgroundLayerState) -> String {
        if state.cleared { return "None" }
        if let path = state.mediaPath, !path.isEmpty {
            let name = state.mediaName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !name.isEmpty { return name }
            return (path as NSString).lastPathComponent
        }
        let name = state.colorName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "None" : name
    }

    /// Tiles in display order: colors (Black first), then the operator's images and videos.
    public static func tiles(
        state: BackgroundLayerState,
        colors: [GradientBackground],
        media: [BackgroundMediaChoice]
    ) -> [MediaBinTile] {
        let mediaLive = !state.cleared && !(state.mediaPath ?? "").isEmpty
        let colorLive = !state.cleared && !mediaLive
        var tiles: [MediaBinTile] = colors.map { color in
            MediaBinTile(
                id: "color:\(color.id)",
                title: color.name,
                kind: .color,
                isLive: colorLive && color.id == state.colorID,
                top: color.top,
                bottom: color.bottom
            )
        }
        tiles += media.map { item in
            var tile = MediaBinTile(
                id: "media:\(item.id)",
                title: item.name,
                kind: item.isVideo ? .video : .image,
                isLive: mediaLive && item.path == state.mediaPath,
                thumbnailPath: item.thumbnailPath ?? (item.isVideo ? nil : item.path)
            )
            tile.behavior = item.behavior
            return tile
        }
        return tiles
    }

    /// Colors always show. Media shows when it is in the chosen folder or playlist (nil = all media).
    public static func filter(_ tiles: [MediaBinTile], mediaIDs: Set<String>?) -> [MediaBinTile] {
        guard let mediaIDs else { return tiles }
        return tiles.filter { tile in tile.mediaID.map { mediaIDs.contains($0) } ?? true }
    }

    /// Background, Slide and Logo layer states for the clear-button row.
    public static func layerStatuses(background: BackgroundLayerState, slideCleared: Bool, hasSlide: Bool, logoShowing: Bool) -> [OperatorLayerStatus] {
        let backgroundLive = !background.cleared && liveName(background) != "None"
        let slideLive = hasSlide && !slideCleared
        return [
            OperatorLayerStatus(id: "background", title: "Background", detail: backgroundLive ? liveName(background) : "Cleared", isLive: backgroundLive),
            OperatorLayerStatus(id: "slide", title: "Slide", detail: slideLive ? "Showing" : "Cleared", isLive: slideLive),
            OperatorLayerStatus(id: "logo", title: "Logo", detail: logoShowing ? "Showing" : "Hidden", isLive: logoShowing),
        ]
    }
}
