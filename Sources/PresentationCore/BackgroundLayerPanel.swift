import Foundation

/// What kind of background a choice in the Background / Media panel is.
public enum BackgroundChoiceKind: String, Equatable, Sendable {
    case color
    case motion
    case image
    case video
}

/// One tile in the Background / Media panel.
public struct BackgroundChoiceTile: Equatable, Identifiable {
    /// Prefixed so colors, motion looks and media never collide: "color:<id>", "motion:<id>", "media:<id>".
    public var id: String
    public var title: String
    public var kind: BackgroundChoiceKind
    public var isLive: Bool
    public var top: RGBAColor?
    public var bottom: RGBAColor?
    /// Image or thumbnail file for media tiles.
    public var thumbnailPath: String?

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
        case .motion: return "Motion"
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

    public init(id: String, name: String, path: String, isVideo: Bool, thumbnailPath: String? = nil) {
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
    public var solidColor: Bool
    public var colorName: String?
    public var colorID: String?
    public var motionName: String
    public var motionID: String

    public init(cleared: Bool, mediaPath: String? = nil, mediaName: String? = nil, mediaIsVideo: Bool = false, solidColor: Bool = false, colorName: String? = nil, colorID: String? = nil, motionName: String = "", motionID: String = "") {
        self.cleared = cleared
        self.mediaPath = mediaPath
        self.mediaName = mediaName
        self.mediaIsVideo = mediaIsVideo
        self.solidColor = solidColor
        self.colorName = colorName
        self.colorID = colorID
        self.motionName = motionName
        self.motionID = motionID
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

public enum BackgroundLayerPanel {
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
        if state.solidColor {
            let name = state.colorName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return name.isEmpty ? "Color" : name
        }
        let motion = state.motionName.trimmingCharacters(in: .whitespacesAndNewlines)
        return motion.isEmpty ? "None" : motion
    }

    /// Tiles in display order: colors, motion looks, then media images and videos.
    public static func tiles(
        state: BackgroundLayerState,
        colors: [GradientBackground],
        motionLooks: [(id: String, name: String, top: RGBAColor, bottom: RGBAColor)],
        media: [BackgroundMediaChoice]
    ) -> [BackgroundChoiceTile] {
        let mediaLive = !state.cleared && !(state.mediaPath ?? "").isEmpty
        let colorLive = !state.cleared && !mediaLive && state.solidColor
        let motionLive = !state.cleared && !mediaLive && !state.solidColor
        var tiles: [BackgroundChoiceTile] = colors.map { color in
            BackgroundChoiceTile(
                id: "color:\(color.id)",
                title: color.name,
                kind: .color,
                isLive: colorLive && color.id == state.colorID,
                top: color.top,
                bottom: color.bottom
            )
        }
        tiles += motionLooks.map { look in
            BackgroundChoiceTile(
                id: "motion:\(look.id)",
                title: look.name,
                kind: .motion,
                isLive: motionLive && look.id == state.motionID,
                top: look.top,
                bottom: look.bottom
            )
        }
        tiles += media.map { item in
            BackgroundChoiceTile(
                id: "media:\(item.id)",
                title: item.name,
                kind: item.isVideo ? .video : .image,
                isLive: mediaLive && item.path == state.mediaPath,
                thumbnailPath: item.thumbnailPath ?? (item.isVideo ? nil : item.path)
            )
        }
        return tiles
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
