import Foundation

/// Image, video, or audio in the media bin. Unknown extensions are not a kind.
public enum LibraryMediaKind: String, Codable, CaseIterable, Equatable {
    case image
    case video
    case audio

    public static func detect(_ path: String) -> LibraryMediaKind? {
        let ext = (path as NSString).pathExtension.lowercased()
        switch ext {
        case "png", "jpg", "jpeg", "heic", "gif", "tif", "tiff", "bmp", "webp":
            return .image
        case "mp4", "mov", "m4v":
            return .video
        case "mp3", "wav", "aac", "m4a", "aiff", "aif", "caf":
            return .audio
        default:
            return nil
        }
    }

    public var title: String {
        switch self {
        case .image: return "Image"
        case .video: return "Video"
        case .audio: return "Audio"
        }
    }
}

public enum MediaScale: String, Codable, CaseIterable, Hashable {
    case fit
    case fill
    case stretch

    public var title: String {
        switch self {
        case .fit: return "Fit"
        case .fill: return "Fill"
        case .stretch: return "Stretch"
        }
    }
}

/// A still holds one frame. Video is allowed to move. Audio is never a picture.
public enum MediaBackgroundMode: String, Codable, CaseIterable, Hashable {
    case still
    case video

    public var title: String {
        switch self {
        case .still: return "Still"
        case .video: return "Video"
        }
    }
}

public enum PlaybackState: String, Codable, CaseIterable, Equatable {
    case stopped
    case playing
    case paused

    public var title: String {
        switch self {
        case .stopped: return "Stopped"
        case .playing: return "Playing"
        case .paused: return "Paused"
        }
    }
}

/// ProPresenter's media Behavior. Background media sits behind the slide
/// text. Foreground media plays in front of it, so the words are hidden
/// while it is live.
public enum MediaBehavior: String, Codable, CaseIterable, Hashable {
    case background
    case foreground

    public var title: String {
        switch self {
        case .background: return "Background"
        case .foreground: return "Foreground"
        }
    }

    /// True when the live media covers the slide and lower-third text.
    public static func coversText(_ item: MediaItem?, backgroundCleared: Bool) -> Bool {
        guard let item, !backgroundCleared else { return false }
        return item.settings.behavior == .foreground
    }
}

public struct MediaSettings: Codable, Equatable {
    public var behavior: MediaBehavior = .background
    public var loop: Bool
    public var trimStart: Double
    public var trimEnd: Double?
    public var scale: MediaScale
    public var background: MediaBackgroundMode
    public var transport: PlaybackState
    public var position: Double
    /// Always true. Video and audio in the bin do not open the speakers.
    public private(set) var muted: Bool

    public init(loop: Bool, trimStart: Double, trimEnd: Double?, scale: MediaScale, background: MediaBackgroundMode, transport: PlaybackState, position: Double) {
        self.loop = loop
        self.trimStart = trimStart
        self.trimEnd = trimEnd
        self.scale = scale
        self.background = background
        self.transport = transport
        self.position = position
        self.muted = true
    }

    private enum CodingKeys: String, CodingKey {
        case behavior, loop, trimStart, trimEnd, scale, background, transport, position, muted
    }

    /// Bins saved before Behavior existed open as Background.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        behavior = try c.decodeIfPresent(MediaBehavior.self, forKey: .behavior) ?? .background
        loop = try c.decode(Bool.self, forKey: .loop)
        trimStart = try c.decode(Double.self, forKey: .trimStart)
        trimEnd = try c.decodeIfPresent(Double.self, forKey: .trimEnd)
        scale = try c.decode(MediaScale.self, forKey: .scale)
        background = try c.decode(MediaBackgroundMode.self, forKey: .background)
        transport = try c.decode(PlaybackState.self, forKey: .transport)
        position = try c.decode(Double.self, forKey: .position)
        muted = true
    }

    public static func standard(for kind: LibraryMediaKind) -> MediaSettings {
        switch kind {
        case .image:
            return MediaSettings(loop: false, trimStart: 0, trimEnd: nil, scale: .fit, background: .still, transport: .stopped, position: 0)
        case .video:
            return MediaSettings(loop: true, trimStart: 0, trimEnd: nil, scale: .fill, background: .video, transport: .paused, position: 0)
        case .audio:
            return MediaSettings(loop: false, trimStart: 0, trimEnd: nil, scale: .fit, background: .still, transport: .stopped, position: 0)
        }
    }

    public func playableEnd(duration: Double?) -> Double {
        if let trimEnd { return max(trimStart, trimEnd) }
        if let duration, duration.isFinite, duration > 0 { return max(trimStart, duration) }
        return max(trimStart, position)
    }

    public func clamped(duration: Double?) -> MediaSettings {
        var copy = self
        copy.muted = true
        copy.trimStart = max(0, trimStart.isFinite ? trimStart : 0)
        if let end = trimEnd, end.isFinite {
            copy.trimEnd = max(copy.trimStart, end)
        } else {
            copy.trimEnd = nil
        }
        if let duration, duration.isFinite, duration > 0, let end = copy.trimEnd {
            copy.trimEnd = min(max(end, copy.trimStart), duration)
            copy.trimStart = min(copy.trimStart, duration)
        }
        let end = max(copy.trimStart, copy.playableEnd(duration: duration))
        let raw = position.isFinite ? position : copy.trimStart
        copy.position = min(max(raw, copy.trimStart), end)
        return copy
    }
}

public enum MediaClock {
    /// Moves the playhead inside the trim. A still holds its frame. Sound stays off.
    public static func advance(_ settings: MediaSettings, duration: Double?, by delta: Double) -> MediaSettings {
        var next = settings.clamped(duration: duration)
        guard next.transport == .playing, delta.isFinite, delta > 0, next.background != .still else { return next }
        let start = next.trimStart
        let end = next.playableEnd(duration: duration)
        let span = end - start
        guard span > 0.000_1 else {
            next.position = end
            return next
        }
        var position = next.position + delta
        if position >= end {
            if next.loop {
                let into = (position - start).truncatingRemainder(dividingBy: span)
                position = start + (into < 0 ? into + span : into)
            } else {
                position = end
                next.transport = .paused
            }
        }
        next.position = position
        return next.clamped(duration: duration)
    }
}

public struct MediaFitRect: Equatable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

public enum MediaFit {
    /// Where the picture lands on the canvas. Fit letterboxes, fill crops, stretch ignores aspect.
    public static func placement(contentWidth: Double, contentHeight: Double, canvasWidth: Double, canvasHeight: Double, scale: MediaScale) -> MediaFitRect {
        guard contentWidth > 0, contentHeight > 0, canvasWidth > 0, canvasHeight > 0 else {
            return MediaFitRect(x: 0, y: 0, width: max(0, canvasWidth), height: max(0, canvasHeight))
        }
        if scale == .stretch {
            return MediaFitRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight)
        }
        let contentAspect = contentWidth / contentHeight
        let canvasAspect = canvasWidth / canvasHeight
        let matchWidth = scale == .fit ? contentAspect > canvasAspect : contentAspect < canvasAspect
        if matchWidth {
            let height = canvasWidth / contentAspect
            return MediaFitRect(x: 0, y: (canvasHeight - height) / 2, width: canvasWidth, height: height)
        }
        let width = canvasHeight * contentAspect
        return MediaFitRect(x: (canvasWidth - width) / 2, y: 0, width: width, height: canvasHeight)
    }
}

public struct MediaItem: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var relativePath: String
    public var kind: LibraryMediaKind
    public var folderID: String?
    public var settings: MediaSettings
    public var duration: Double?
    public var width: Int?
    public var height: Int?
    public var thumbnailRelativePath: String?

    public init(id: String, name: String, relativePath: String, kind: LibraryMediaKind, folderID: String?, settings: MediaSettings, duration: Double? = nil, width: Int? = nil, height: Int? = nil, thumbnailRelativePath: String? = nil) {
        self.id = id
        self.name = name
        self.relativePath = relativePath
        self.kind = kind
        self.folderID = folderID
        self.settings = settings
        self.duration = duration
        self.width = width
        self.height = height
        self.thumbnailRelativePath = thumbnailRelativePath
    }

    public var canBeBackground: Bool { kind == .image || kind == .video }
}

public struct MediaFolder: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var parentID: String?

    public init(id: String, name: String, parentID: String?) {
        self.id = id
        self.name = name
        self.parentID = parentID
    }
}

public struct MediaPlaylist: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var itemIDs: [String]

    public init(id: String, name: String, itemIDs: [String] = []) {
        self.id = id
        self.name = name
        self.itemIDs = itemIDs
    }
}

public enum LogoPreset: String, Codable, CaseIterable, Equatable {
    case fullScreen
    case cornerBug
    case custom

    public var title: String {
        switch self {
        case .fullScreen: return "Full screen"
        case .cornerBug: return "Corner bug"
        case .custom: return "Custom"
        }
    }
}

public struct LogoPlacement: Codable, Equatable {
    public var preset: LogoPreset
    /// Top-left of the logo box, as a fraction of the screen.
    public var x: Double
    public var y: Double
    /// Width and height of the box, as a fraction of the screen.
    public var scale: Double
    public var opacity: Double
    public var fadeIn: Double
    public var fadeOut: Double

    public init(preset: LogoPreset, x: Double, y: Double, scale: Double, opacity: Double, fadeIn: Double, fadeOut: Double) {
        self.preset = preset
        self.x = x
        self.y = y
        self.scale = scale
        self.opacity = opacity
        self.fadeIn = fadeIn
        self.fadeOut = fadeOut
    }

    public static func make(_ preset: LogoPreset) -> LogoPlacement {
        switch preset {
        case .fullScreen:
            return LogoPlacement(preset: .fullScreen, x: 0, y: 0, scale: 1, opacity: 1, fadeIn: 0.35, fadeOut: 0.35)
        case .cornerBug:
            return LogoPlacement(preset: .cornerBug, x: 0.82, y: 0.04, scale: 0.14, opacity: 0.92, fadeIn: 0.2, fadeOut: 0.2)
        case .custom:
            return LogoPlacement.legacyCenter
        }
    }

    /// The centered mark the booth used before presets existed.
    public static let legacyCenter = LogoPlacement(preset: .custom, x: 0.29, y: 0.25, scale: 0.42, opacity: 1, fadeIn: 0.35, fadeOut: 0.35)

    public func clamped() -> LogoPlacement {
        LogoPlacement(
            preset: preset,
            x: min(1, max(0, x.isFinite ? x : 0)),
            y: min(1, max(0, y.isFinite ? y : 0)),
            scale: min(1, max(0.05, scale.isFinite ? scale : 1)),
            opacity: min(1, max(0, opacity.isFinite ? opacity : 1)),
            fadeIn: min(10, max(0, fadeIn.isFinite ? fadeIn : 0)),
            fadeOut: min(10, max(0, fadeOut.isFinite ? fadeOut : 0))
        )
    }
}

public struct SavedLogo: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var relativePath: String
    public var placement: LogoPlacement

    public init(id: String, name: String, relativePath: String, placement: LogoPlacement) {
        self.id = id
        self.name = name
        self.relativePath = relativePath
        self.placement = placement.clamped()
    }
}

public struct LogoLayerState: Codable, Equatable {
    public var logos: [SavedLogo]
    public var activeID: String?
    public var visible: Bool

    public init(logos: [SavedLogo] = [], activeID: String? = nil, visible: Bool = false) {
        self.logos = logos
        self.activeID = activeID
        self.visible = visible
    }

    public var active: SavedLogo? {
        guard let activeID else { return nil }
        return logos.first { $0.id == activeID }
    }

    public mutating func toggle() {
        visible.toggle()
    }

    @discardableResult
    public mutating func select(id: String) -> Bool {
        guard logos.contains(where: { $0.id == id }) else { return false }
        activeID = id
        return true
    }

    @discardableResult
    public mutating func apply(preset: LogoPreset) -> Bool {
        guard let index = logos.firstIndex(where: { $0.id == activeID }) else { return false }
        logos[index].placement = LogoPlacement.make(preset)
        return true
    }

    @discardableResult
    public mutating func setFade(fadeIn: Double, fadeOut: Double) -> Bool {
        guard let index = logos.firstIndex(where: { $0.id == activeID }) else { return false }
        var placement = logos[index].placement
        placement.fadeIn = fadeIn
        placement.fadeOut = fadeOut
        logos[index].placement = placement.clamped()
        return true
    }
}

public enum MediaDropTarget: Equatable {
    case root
    case folder(String)
    case playlist(String)
    case orderItem(Int)
    case slide(String)
    case logo
}

public struct MediaDrop: Equatable {
    public var paths: [String]
    public var itemIDs: [String]
    public var target: MediaDropTarget

    public init(paths: [String] = [], itemIDs: [String] = [], target: MediaDropTarget) {
        self.paths = paths
        self.itemIDs = itemIDs
        self.target = target
    }
}

public struct MediaLibrary: Codable, Equatable {
    public var folders: [MediaFolder]
    public var items: [MediaItem]
    public var playlists: [MediaPlaylist]
    public var logos: LogoLayerState

    public init(folders: [MediaFolder] = [], items: [MediaItem] = [], playlists: [MediaPlaylist] = [], logos: LogoLayerState = LogoLayerState()) {
        self.folders = folders
        self.items = items
        self.playlists = playlists
        self.logos = logos
    }

    public mutating func forceMuted() {
        for index in items.indices {
            items[index].settings = items[index].settings.clamped(duration: items[index].duration)
        }
    }

    public func search(text: String, kind: LibraryMediaKind?, folderID: String?, playlistID: String?) -> [MediaItem] {
        var pool = items
        if let playlistID, let playlist = playlists.first(where: { $0.id == playlistID }) {
            pool = playlist.itemIDs.compactMap { id in items.first { $0.id == id } }
        } else if let folderID {
            let allowed = folderIDs(rootedAt: folderID)
            pool = items.filter { item in
                guard let folder = item.folderID else { return false }
                return allowed.contains(folder)
            }
        }
        if let kind {
            pool = pool.filter { $0.kind == kind }
        }
        let needle = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return pool }
        let folded = needle.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return pool.filter { item in
            item.name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(folded)
        }
    }

    public func folderIDs(rootedAt id: String) -> Set<String> {
        var allowed: Set<String> = [id]
        var pending = [id]
        while let current = pending.popLast() {
            for folder in folders where folder.parentID == current && !allowed.contains(folder.id) {
                allowed.insert(folder.id)
                pending.append(folder.id)
            }
        }
        return allowed
    }

    @discardableResult
    public mutating func addFolder(name: String, parentID: String?) -> MediaFolder? {
        let clean = MediaLibrary.cleanName(name)
        guard !clean.isEmpty else { return nil }
        if let parentID, !folders.contains(where: { $0.id == parentID }) { return nil }
        if let existing = folders.first(where: { $0.parentID == parentID && $0.name.caseInsensitiveCompare(clean) == .orderedSame }) {
            return existing
        }
        let folder = MediaFolder(id: UUID().uuidString, name: clean, parentID: parentID)
        folders.append(folder)
        return folder
    }

    @discardableResult
    public mutating func addPlaylist(name: String) -> MediaPlaylist? {
        let clean = MediaLibrary.cleanName(name)
        guard !clean.isEmpty else { return nil }
        let playlist = MediaPlaylist(id: UUID().uuidString, name: clean)
        playlists.append(playlist)
        return playlist
    }

    @discardableResult
    public mutating func addItem(_ itemID: String, toPlaylist playlistID: String) -> Bool {
        guard items.contains(where: { $0.id == itemID }),
              let index = playlists.firstIndex(where: { $0.id == playlistID }) else { return false }
        if !playlists[index].itemIDs.contains(itemID) {
            playlists[index].itemIDs.append(itemID)
        }
        return true
    }

    @discardableResult
    public mutating func reorder(playlist playlistID: String, itemID: String, to index: Int) -> Bool {
        guard let playlistIndex = playlists.firstIndex(where: { $0.id == playlistID }),
              let from = playlists[playlistIndex].itemIDs.firstIndex(of: itemID) else { return false }
        var ids = playlists[playlistIndex].itemIDs
        ids.remove(at: from)
        let clamped = min(max(0, index), ids.count)
        ids.insert(itemID, at: clamped)
        playlists[playlistIndex].itemIDs = ids
        return true
    }

    @discardableResult
    public mutating func moveItem(_ itemID: String, toFolder folderID: String?) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return false }
        if let folderID, !folders.contains(where: { $0.id == folderID }) { return false }
        items[index].folderID = folderID
        return true
    }

    @discardableResult
    public mutating func rename(_ itemID: String, to name: String) -> Bool {
        let clean = MediaLibrary.cleanName(name)
        guard !clean.isEmpty, let index = items.firstIndex(where: { $0.id == itemID }) else { return false }
        items[index].name = clean
        return true
    }

    /// Takes an item out of the bin and every playlist. The copied file stays on disk.
    @discardableResult
    public mutating func remove(_ itemID: String) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return false }
        items.remove(at: index)
        for p in playlists.indices { playlists[p].itemIDs.removeAll { $0 == itemID } }
        return true
    }

    @discardableResult
    public mutating func removeItem(_ itemID: String, fromPlaylist playlistID: String) -> Bool {
        guard let index = playlists.firstIndex(where: { $0.id == playlistID }) else { return false }
        playlists[index].itemIDs.removeAll { $0 == itemID }
        return true
    }

    public static func cleanName(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        return String(trimmed.prefix(80))
    }
}
