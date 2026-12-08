import Foundation

public struct MediaAssignment: Equatable {
    public var itemID: String
    public var path: String
    public var kind: String
    public var orderIndex: Int?
    public var slideID: String?

    public init(itemID: String, path: String, kind: String, orderIndex: Int?, slideID: String?) {
        self.itemID = itemID
        self.path = path
        self.kind = kind
        self.orderIndex = orderIndex
        self.slideID = slideID
    }
}

public struct MediaSettingsPatch: Equatable {
    public var behavior: MediaBehavior?
    public var loop: Bool?
    public var trimStart: Double?
    public var trimEnd: Double?
    public var clearTrimEnd: Bool
    public var scale: MediaScale?
    public var background: MediaBackgroundMode?
    public var transport: PlaybackState?
    public var position: Double?

    public init(loop: Bool? = nil, trimStart: Double? = nil, trimEnd: Double? = nil, clearTrimEnd: Bool = false, scale: MediaScale? = nil, background: MediaBackgroundMode? = nil, transport: PlaybackState? = nil, position: Double? = nil, behavior: MediaBehavior? = nil) {
        self.behavior = behavior
        self.loop = loop
        self.trimStart = trimStart
        self.trimEnd = trimEnd
        self.clearTrimEnd = clearTrimEnd
        self.scale = scale
        self.background = background
        self.transport = transport
        self.position = position
    }
}

/// The media bin and the logo layer. File copies and JSON only. It never opens a window or the speakers.
public final class MediaLibraryService {
    public let store: MediaLibraryStore
    public var probe: MediaProbing
    public private(set) var library: MediaLibrary

    public func snapshot() -> MediaLibrary {
        lock.lock()
        defer { lock.unlock() }
        return library
    }
    public var allowImport: () -> Bool = { true }
    public var onChanged: (() -> Void)?
    public var onBackground: ((MediaAssignment) -> Void)?
    public var onLogo: ((LogoLayerState) -> Void)?

    private let lock = NSLock()
    private let fileLimit = 400
    private let depthLimit = 8

    public init(root: URL, probe: MediaProbing? = nil) {
        store = MediaLibraryStore(root: root)
        self.probe = probe ?? MediaProbeFactory.make()
        library = store.loadOrEmpty()
    }

    public func item(id: String) -> MediaItem? {
        lock.lock()
        defer { lock.unlock() }
        return library.items.first { $0.id == id }
    }

    public func item(atPath path: String) -> MediaItem? {
        let wanted = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
        lock.lock()
        defer { lock.unlock() }
        return library.items.first { item in
            store.fileURL(relativePath: item.relativePath).standardizedFileURL.resolvingSymlinksInPath().path == wanted
        }
    }

    public func fileURL(for item: MediaItem) -> URL {
        store.fileURL(relativePath: item.relativePath)
    }

    public func fileURL(for logo: SavedLogo) -> URL {
        store.fileURL(relativePath: logo.relativePath)
    }

    public func list(text: String = "", kind: String? = nil, folderID: String? = nil, playlistID: String? = nil) -> [String: Any] {
        lock.lock()
        let snapshot = library
        lock.unlock()
        let parsed = kind.flatMap { value -> LibraryMediaKind? in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if trimmed.isEmpty || trimmed == "all" { return nil }
            return LibraryMediaKind(rawValue: trimmed)
        }
        let items = snapshot.search(text: text, kind: parsed, folderID: folderID, playlistID: playlistID)
        return [
            "root": store.root.path,
            "muted": true,
            "videosAreMuted": true,
            "folders": snapshot.folders.map(Self.folderJSON),
            "playlists": snapshot.playlists.map(Self.playlistJSON),
            "items": items.map { Self.itemJSON($0, root: store.root) },
            "logos": Self.logoJSON(snapshot.logos, root: store.root),
        ]
    }

    @discardableResult
    public func importPaths(_ paths: [String], folderID: String? = nil, role: String = "media", trusted: Bool = false) throws -> [String: Any] {
        guard allowImport() else {
            throw MediaLibraryError.message("Sunday lock is on. Media imports wait until the lock is off.")
        }
        let wantsLogo = role.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "logo"
        var importedItems: [MediaItem] = []
        var importedLogos: [SavedLogo] = []
        var count = 0
        do {
            for raw in paths {
                let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                let url = URL(fileURLWithPath: trimmed).standardizedFileURL
                try importEntry(url, folderID: folderID, logo: wantsLogo, trusted: trusted, depth: 0, count: &count, items: &importedItems, logos: &importedLogos)
            }
        } catch {
            if !importedItems.isEmpty || !importedLogos.isEmpty {
                _ = commit()
                onChanged?()
            }
            throw error
        }
        if importedItems.isEmpty && importedLogos.isEmpty {
            throw MediaLibraryError.message("No image, video, or audio files were found.")
        }
        let snapshot = commit()
        onChanged?()
        return [
            "imported": importedItems.map { Self.itemJSON($0, root: store.root) },
            "logos": Self.logoJSON(snapshot.logos, root: store.root),
            "muted": true,
        ]
    }

    /// Operator open panel. The person already chose these files, so the home-folder check is skipped.
    @discardableResult
    public func importURLs(_ urls: [URL], folderID: String? = nil, role: String = "media") throws -> [String: Any] {
        try importPaths(urls.map(\.path), folderID: folderID, role: role, trusted: true)
    }

    @discardableResult
    public func setBackground(itemID: String, orderIndex: Int?, slideID: String?) throws -> MediaAssignment {
        if orderIndex == nil && (slideID?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false) {
            throw MediaLibraryError.message("Choose a service item or a slide.")
        }
        lock.lock()
        guard let index = library.items.firstIndex(where: { $0.id == itemID }) else {
            lock.unlock()
            throw MediaLibraryError.message("No media with that id.")
        }
        guard library.items[index].canBeBackground else {
            lock.unlock()
            throw MediaLibraryError.message("Audio cannot be a background. Pick an image or a video.")
        }
        if library.items[index].kind == .video && library.items[index].settings.background == .video {
            library.items[index].settings.transport = .playing
        }
        library.items[index].settings = library.items[index].settings.clamped(duration: library.items[index].duration)
        let item = library.items[index]
        lock.unlock()
        let assignment = MediaAssignment(
            itemID: item.id,
            path: fileURL(for: item).path,
            kind: item.kind.rawValue,
            orderIndex: orderIndex,
            slideID: slideID?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        )
        _ = commit()
        onBackground?(assignment)
        onChanged?()
        return assignment
    }

    @discardableResult
    public func addFolder(name: String, parentID: String?) throws -> MediaFolder {
        lock.lock()
        guard let folder = library.addFolder(name: name, parentID: parentID?.nilIfEmpty) else {
            lock.unlock()
            throw MediaLibraryError.message("Give the folder a name.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
        return folder
    }

    @discardableResult
    public func addPlaylist(name: String) throws -> MediaPlaylist {
        lock.lock()
        guard let playlist = library.addPlaylist(name: name) else {
            lock.unlock()
            throw MediaLibraryError.message("Give the playlist a name.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
        return playlist
    }

    @discardableResult
    public func addToPlaylist(itemID: String, playlistID: String) throws -> MediaPlaylist {
        lock.lock()
        guard library.addItem(itemID, toPlaylist: playlistID),
              let playlist = library.playlists.first(where: { $0.id == playlistID }) else {
            lock.unlock()
            throw MediaLibraryError.message("That item or playlist is not in the bin.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
        return playlist
    }

    @discardableResult
    public func reorderPlaylist(playlistID: String, itemID: String, to index: Int) throws -> MediaPlaylist {
        lock.lock()
        guard library.reorder(playlist: playlistID, itemID: itemID, to: index),
              let playlist = library.playlists.first(where: { $0.id == playlistID }) else {
            lock.unlock()
            throw MediaLibraryError.message("That item is not in the playlist.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
        return playlist
    }

    @discardableResult
    public func move(itemID: String, folderID: String?) throws -> MediaItem {
        lock.lock()
        guard library.moveItem(itemID, toFolder: folderID?.nilIfEmpty),
              let item = library.items.first(where: { $0.id == itemID }) else {
            lock.unlock()
            throw MediaLibraryError.message("That item or folder is not in the bin.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
        return item
    }

    @discardableResult
    public func rename(itemID: String, name: String) throws -> MediaItem {
        lock.lock()
        guard library.rename(itemID, to: name), let item = library.items.first(where: { $0.id == itemID }) else {
            lock.unlock()
            throw MediaLibraryError.message("Give the media a name.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
        return item
    }

    public func remove(itemID: String) throws {
        lock.lock()
        guard library.remove(itemID) else {
            lock.unlock()
            throw MediaLibraryError.message("That media is not in the bin.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
    }

    public func removeFromPlaylist(itemID: String, playlistID: String) throws {
        lock.lock()
        guard library.removeItem(itemID, fromPlaylist: playlistID) else {
            lock.unlock()
            throw MediaLibraryError.message("No playlist with that id.")
        }
        lock.unlock()
        _ = commit()
        onChanged?()
    }

    @discardableResult
    public func updateSettings(id: String, patch: MediaSettingsPatch) throws -> MediaItem {
        lock.lock()
        guard let index = library.items.firstIndex(where: { $0.id == id }) else {
            lock.unlock()
            throw MediaLibraryError.message("No media with that id.")
        }
        var settings = library.items[index].settings
        if let behavior = patch.behavior { settings.behavior = behavior }
        if let loop = patch.loop { settings.loop = loop }
        if let trimStart = patch.trimStart { settings.trimStart = trimStart }
        if patch.clearTrimEnd { settings.trimEnd = nil }
        if let trimEnd = patch.trimEnd { settings.trimEnd = trimEnd }
        if let scale = patch.scale { settings.scale = scale }
        if let background = patch.background {
            settings.background = library.items[index].kind == .video ? background : .still
            if settings.background == .still, settings.transport == .playing {
                settings.transport = .paused
            }
        }
        if let transport = patch.transport { settings.transport = transport }
        if let position = patch.position {
            settings.position = position
            if settings.transport == .playing { settings.transport = .paused }
        }
        if library.items[index].kind == .image {
            settings.background = .still
            settings.transport = .stopped
        }
        if settings.transport == .playing, library.items[index].kind == .video, settings.background == .still {
            settings.background = .video
        }
        library.items[index].settings = settings.clamped(duration: library.items[index].duration)
        let item = library.items[index]
        lock.unlock()
        _ = commit()
        onChanged?()
        return item
    }

    @discardableResult
    public func setTransport(id: String, action: String, position: Double?) throws -> MediaItem {
        let name = action.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch name {
        case "play":
            return try updateSettings(id: id, patch: MediaSettingsPatch(background: libraryKind(id) == .video ? .video : nil, transport: .playing))
        case "pause":
            return try updateSettings(id: id, patch: MediaSettingsPatch(transport: .paused, position: position))
        case "scrub":
            guard let position else { throw MediaLibraryError.message("Scrub needs a position in seconds.") }
            return try updateSettings(id: id, patch: MediaSettingsPatch(transport: .paused, position: position))
        default:
            throw MediaLibraryError.message("Use play, pause, or scrub.")
        }
    }

    @discardableResult
    public func toggleLogo(notify: Bool = true) -> LogoLayerState {
        lock.lock()
        library.logos.toggle()
        let state = library.logos
        lock.unlock()
        _ = commit()
        if notify { onLogo?(state) }
        onChanged?()
        return state
    }

    @discardableResult
    public func setLogoVisible(_ visible: Bool, notify: Bool = true) -> LogoLayerState {
        lock.lock()
        library.logos.visible = visible
        let state = library.logos
        lock.unlock()
        _ = commit()
        if notify { onLogo?(state) }
        onChanged?()
        return state
    }

    @discardableResult
    public func selectLogo(id: String) throws -> LogoLayerState {
        lock.lock()
        guard library.logos.select(id: id) else {
            lock.unlock()
            throw MediaLibraryError.message("No logo with that id.")
        }
        let state = library.logos
        lock.unlock()
        _ = commit()
        onLogo?(state)
        onChanged?()
        return state
    }

    @discardableResult
    public func setLogoPreset(_ name: String) throws -> LogoLayerState {
        guard let preset = LogoPreset(rawValue: name), preset != .custom else {
            throw MediaLibraryError.message("Choose full screen or corner bug.")
        }
        lock.lock()
        guard library.logos.apply(preset: preset) else {
            lock.unlock()
            throw MediaLibraryError.message("Import a logo first.")
        }
        let state = library.logos
        lock.unlock()
        _ = commit()
        onLogo?(state)
        onChanged?()
        return state
    }

    @discardableResult
    public func setLogoFade(fadeIn: Double, fadeOut: Double) throws -> LogoLayerState {
        lock.lock()
        guard library.logos.setFade(fadeIn: fadeIn, fadeOut: fadeOut) else {
            lock.unlock()
            throw MediaLibraryError.message("Import a logo first.")
        }
        let state = library.logos
        lock.unlock()
        _ = commit()
        onLogo?(state)
        onChanged?()
        return state
    }

    @discardableResult
    public func apply(drop: MediaDrop, trusted: Bool = false) throws -> [String: Any] {
        switch drop.target {
        case .logo:
            return try importPaths(drop.paths, role: "logo", trusted: trusted)
        case .root:
            try relocate(drop.itemIDs, folderID: nil)
            return try importIncoming(drop.paths, folderID: nil, trusted: trusted)
        case .folder(let id):
            try relocate(drop.itemIDs, folderID: id)
            return try importIncoming(drop.paths, folderID: id, trusted: trusted)
        case .playlist(let id):
            for item in drop.itemIDs where !item.isEmpty {
                try addToPlaylist(itemID: item, playlistID: id)
            }
            if drop.paths.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                let imported = try importPaths(drop.paths, trusted: trusted)
                let newIDs = (imported["imported"] as? [[String: Any]])?.compactMap { $0["id"] as? String } ?? []
                for item in newIDs {
                    try addToPlaylist(itemID: item, playlistID: id)
                }
            }
            return list()
        case .orderItem(let index):
            return try dropBackground(drop, orderIndex: index, slideID: nil, trusted: trusted)
        case .slide(let slideID):
            return try dropBackground(drop, orderIndex: nil, slideID: slideID, trusted: trusted)
        }
    }

    public func handle(method: String, segments: [String], query: [String: String], body: [String: Any]) throws -> ControlResponse {
        if method == "GET" && segments == ["v1", "media"] {
            return .ok(list(text: query["q"] ?? "", kind: query["kind"], folderID: query["folder"], playlistID: query["playlist"]))
        }
        if method == "GET" && segments == ["v1", "logo"] {
            lock.lock()
            let logos = library.logos
            lock.unlock()
            return .ok(Self.logoJSON(logos, root: store.root))
        }
        if method == "POST" && segments == ["v1", "media", "import"] {
            let paths = Self.paths(in: body)
            guard !paths.isEmpty else { throw MediaLibraryError.message("Give a file or folder path.") }
            return .ok(try importPaths(paths, folderID: Self.string(body["folder"]), role: Self.string(body["role"]) ?? "media"))
        }
        if method == "POST" && segments == ["v1", "media", "background"] {
            let id = Self.string(body["id"]) ?? ""
            guard !id.isEmpty else { throw MediaLibraryError.message("Give a media id.") }
            let order = Self.int(body["item"])
            let slide = Self.string(body["slide"])
            let assignment = try setBackground(itemID: id, orderIndex: order, slideID: slide)
            return .ok([
                "id": assignment.itemID,
                "path": assignment.path,
                "kind": assignment.kind,
                "item": assignment.orderIndex.map { $0 as Any } ?? NSNull(),
                "slide": assignment.slideID.map { $0 as Any } ?? NSNull(),
                "muted": true,
            ])
        }
        if method == "POST" && segments == ["v1", "media", "settings"] {
            let id = Self.string(body["id"]) ?? ""
            guard !id.isEmpty else { throw MediaLibraryError.message("Give a media id.") }
            let patch = MediaSettingsPatch(
                loop: body["loop"] as? Bool,
                trimStart: Self.double(body["trimStart"]),
                trimEnd: Self.double(body["trimEnd"]),
                clearTrimEnd: body["trimEnd"] is NSNull,
                scale: Self.string(body["scale"]).flatMap(MediaScale.init(rawValue:)),
                background: Self.string(body["background"]).flatMap(MediaBackgroundMode.init(rawValue:)),
                transport: Self.string(body["transport"]).flatMap(PlaybackState.init(rawValue:)),
                position: Self.double(body["position"]),
                behavior: Self.string(body["behavior"]).flatMap(MediaBehavior.init(rawValue:))
            )
            let item = try updateSettings(id: id, patch: patch)
            return .ok(Self.itemJSON(item, root: store.root))
        }
        if method == "POST" && segments == ["v1", "media", "transport"] {
            let id = Self.string(body["id"]) ?? ""
            let action = Self.string(body["action"]) ?? ""
            let item = try setTransport(id: id, action: action, position: Self.double(body["position"]))
            return .ok(Self.itemJSON(item, root: store.root))
        }
        if method == "POST" && segments == ["v1", "media", "folders"] {
            let folder = try addFolder(name: Self.string(body["name"]) ?? "", parentID: Self.string(body["parent"]))
            return .ok(Self.folderJSON(folder))
        }
        if method == "POST" && segments == ["v1", "media", "playlists"] {
            let playlist = try addPlaylist(name: Self.string(body["name"]) ?? "")
            return .ok(Self.playlistJSON(playlist))
        }
        if method == "POST" && segments == ["v1", "media", "playlists", "add"] {
            let playlist = try addToPlaylist(itemID: Self.string(body["id"]) ?? "", playlistID: Self.string(body["playlist"]) ?? "")
            return .ok(Self.playlistJSON(playlist))
        }
        if method == "POST" && segments == ["v1", "media", "drop"] {
            let drop = try Self.drop(from: body)
            return .ok(try apply(drop: drop))
        }
        if method == "POST" && segments == ["v1", "logo", "toggle"] {
            let state = toggleLogo()
            return .ok(Self.logoJSON(state, root: store.root))
        }
        if method == "POST" && segments == ["v1", "logo", "active"] {
            let state = try selectLogo(id: Self.string(body["id"]) ?? "")
            return .ok(Self.logoJSON(state, root: store.root))
        }
        if method == "POST" && segments == ["v1", "logo", "preset"] {
            let state = try setLogoPreset(Self.string(body["preset"]) ?? "")
            return .ok(Self.logoJSON(state, root: store.root))
        }
        if method == "POST" && segments == ["v1", "logo", "fade"] {
            let state = try setLogoFade(fadeIn: Self.double(body["fadeIn"]) ?? 0.35, fadeOut: Self.double(body["fadeOut"]) ?? 0.35)
            return .ok(Self.logoJSON(state, root: store.root))
        }
        return .error(404, "No route for \(method) /" + segments.joined(separator: "/"))
    }

    private func libraryKind(_ id: String) -> LibraryMediaKind? {
        lock.lock()
        defer { lock.unlock() }
        return library.items.first { $0.id == id }?.kind
    }

    private func importIncoming(_ paths: [String], folderID: String?, trusted: Bool) throws -> [String: Any] {
        if paths.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            return try importPaths(paths, folderID: folderID, trusted: trusted)
        }
        return list()
    }

    private func relocate(_ ids: [String], folderID: String?) throws {
        for id in ids where !id.isEmpty {
            try move(itemID: id, folderID: folderID)
        }
    }

    private func dropBackground(_ drop: MediaDrop, orderIndex: Int?, slideID: String?, trusted: Bool) throws -> [String: Any] {
        var itemID = drop.itemIDs.first { id in
            item(id: id)?.canBeBackground == true
        }
        if itemID == nil && !drop.paths.isEmpty {
            let imported = try importPaths(drop.paths, trusted: trusted)
            itemID = (imported["imported"] as? [[String: Any]])?.compactMap { row -> String? in
                guard let id = row["id"] as? String, let kind = row["kind"] as? String, kind != "audio" else { return nil }
                return id
            }.first
        }
        guard let itemID else { throw MediaLibraryError.message("Drop an image or a video.") }
        let assignment = try setBackground(itemID: itemID, orderIndex: orderIndex, slideID: slideID)
        return [
            "id": assignment.itemID,
            "path": assignment.path,
            "kind": assignment.kind,
            "muted": true,
        ]
    }

    private func importEntry(_ url: URL, folderID: String?, logo: Bool, trusted: Bool, depth: Int, count: inout Int, items: inout [MediaItem], logos: inout [SavedLogo]) throws {
        if count >= fileLimit || depth > depthLimit { return }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            throw MediaLibraryError.message("That file is not there.")
        }
        let resolved = url.resolvingSymlinksInPath()
        if !trusted && !MediaLibraryStore.isAllowedImport(resolved) {
            throw MediaLibraryError.message("Import from your home folder, a temporary folder, or an external drive.")
        }
        if isInsideStore(resolved) {
            throw MediaLibraryError.message("That file is already in the media bin.")
        }
        if isDirectory.boolValue {
            if logo { throw MediaLibraryError.message("A logo is one image, not a folder.") }
            let folder = try addFolder(name: url.lastPathComponent, parentID: folderID)
            let children = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
            for child in children.sorted(by: { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }) {
                if child.lastPathComponent.hasPrefix(".") { continue }
                let childResolved = child.resolvingSymlinksInPath()
                guard childResolved.path.hasPrefix(resolved.path + "/") || childResolved.path == resolved.path else { continue }
                try importEntry(child, folderID: folder.id, logo: false, trusted: trusted, depth: depth + 1, count: &count, items: &items, logos: &logos)
            }
            return
        }
        guard let kind = LibraryMediaKind.detect(url.path) else { return }
        if logo && kind != .image { throw MediaLibraryError.message("Choose a PNG or JPEG for the logo.") }
        try store.prepare()
        let id = UUID().uuidString
        let ext = url.pathExtension.lowercased()
        let directory = logo ? store.logoDirectory : store.mediaDirectory
        let destination = directory.appendingPathComponent("\(id).\(ext)")
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        let facts = probe.inspect(file: url, kind: kind)
        try FileManager.default.copyItem(at: url, to: destination)
        var thumbnail: String?
        if let jpeg = facts.thumbnailJPEG, !jpeg.isEmpty {
            try? FileManager.default.createDirectory(at: store.thumbnailDirectory, withIntermediateDirectories: true)
            let thumb = store.thumbnailDirectory.appendingPathComponent("\(id).jpg")
            try? jpeg.write(to: thumb)
            thumbnail = "Thumbnails/\(id).jpg"
        }
        if logo {
            let saved = SavedLogo(
                id: id,
                name: MediaLibrary.cleanName(url.deletingPathExtension().lastPathComponent),
                relativePath: "Logos/\(id).\(ext)",
                placement: LogoPlacement.make(.fullScreen)
            )
            lock.lock()
            library.logos.logos.append(saved)
            if library.logos.activeID == nil { library.logos.activeID = saved.id }
            lock.unlock()
            logos.append(saved)
        } else {
            let relative = "Media/\(id).\(ext)"
            let settings = MediaSettings.standard(for: kind).clamped(duration: facts.duration)
            let item = MediaItem(
                id: id,
                name: MediaLibrary.cleanName(url.deletingPathExtension().lastPathComponent),
                relativePath: relative,
                kind: kind,
                folderID: folderID,
                settings: settings,
                duration: facts.duration,
                width: facts.width,
                height: facts.height,
                thumbnailRelativePath: thumbnail
            )
            lock.lock()
            library.items.append(item)
            lock.unlock()
            items.append(item)
        }
        count += 1
    }

    private func isInsideStore(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        for directory in [store.mediaDirectory, store.logoDirectory, store.thumbnailDirectory] {
            let root = directory.standardizedFileURL.resolvingSymlinksInPath().path
            if path == root || path.hasPrefix(root + "/") { return true }
        }
        return false
    }

    @discardableResult
    private func commit() -> MediaLibrary {
        lock.lock()
        library.forceMuted()
        let snapshot = library
        lock.unlock()
        try? store.save(snapshot)
        return snapshot
    }

    private static func itemJSON(_ item: MediaItem, root: URL) -> [String: Any] {
        let file = root.appendingPathComponent(item.relativePath)
        var json: [String: Any] = [
            "id": item.id,
            "name": item.name,
            "path": file.path,
            "relativePath": item.relativePath,
            "kind": item.kind.rawValue,
            "loop": item.settings.loop,
            "trimStart": item.settings.trimStart,
            "scale": item.settings.scale.rawValue,
            "background": item.settings.background.rawValue,
            "behavior": item.settings.behavior.rawValue,
            "transport": item.settings.transport.rawValue,
            "position": item.settings.position,
            "muted": true,
        ]
        json["folder"] = item.folderID ?? NSNull()
        json["trimEnd"] = item.settings.trimEnd ?? NSNull()
        json["duration"] = item.duration ?? NSNull()
        json["width"] = item.width ?? NSNull()
        json["height"] = item.height ?? NSNull()
        if let thumb = item.thumbnailRelativePath {
            json["thumbnail"] = root.appendingPathComponent(thumb).path
        }
        return json
    }

    private static func folderJSON(_ folder: MediaFolder) -> [String: Any] {
        ["id": folder.id, "name": folder.name, "parent": folder.parentID ?? NSNull()]
    }

    private static func playlistJSON(_ playlist: MediaPlaylist) -> [String: Any] {
        ["id": playlist.id, "name": playlist.name, "items": playlist.itemIDs]
    }

    private static func logoJSON(_ state: LogoLayerState, root: URL) -> [String: Any] {
        let logos: [[String: Any]] = state.logos.map { logo in
            let placement = logo.placement
            return [
                "id": logo.id,
                "name": logo.name,
                "path": root.appendingPathComponent(logo.relativePath).path,
                "preset": placement.preset.rawValue,
                "x": placement.x,
                "y": placement.y,
                "scale": placement.scale,
                "opacity": placement.opacity,
                "fadeIn": placement.fadeIn,
                "fadeOut": placement.fadeOut,
            ]
        }
        return [
            "logos": logos,
            "active": state.activeID ?? NSNull(),
            "visible": state.visible,
            "muted": true,
        ]
    }

    private static func paths(in body: [String: Any]) -> [String] {
        if let many = body["paths"] as? [String] { return many }
        if let many = body["paths"] as? [Any] { return many.compactMap { $0 as? String } }
        if let one = string(body["path"]) { return [one] }
        return []
    }

    private static func drop(from body: [String: Any]) throws -> MediaDrop {
        let target = string(body["target"]) ?? "root"
        let paths = paths(in: body)
        let items = (body["items"] as? [String]) ?? (body["items"] as? [Any])?.compactMap { $0 as? String } ?? []
        switch target {
        case "root": return MediaDrop(paths: paths, itemIDs: items, target: .root)
        case "folder":
            guard let id = string(body["folder"]) else { throw MediaLibraryError.message("Name a folder.") }
            return MediaDrop(paths: paths, itemIDs: items, target: .folder(id))
        case "playlist":
            guard let id = string(body["playlist"]) else { throw MediaLibraryError.message("Name a playlist.") }
            return MediaDrop(paths: paths, itemIDs: items, target: .playlist(id))
        case "order":
            guard let index = int(body["item"]) else { throw MediaLibraryError.message("Name a service item.") }
            return MediaDrop(paths: paths, itemIDs: items, target: .orderItem(index))
        case "slide":
            guard let id = string(body["slide"]) else { throw MediaLibraryError.message("Name a slide.") }
            return MediaDrop(paths: paths, itemIDs: items, target: .slide(id))
        case "logo":
            return MediaDrop(paths: paths, itemIDs: items, target: .logo)
        default:
            throw MediaLibraryError.message("Unknown drop target \(target).")
        }
    }

    private static func string(_ value: Any?) -> String? {
        guard let text = value as? String else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func int(_ value: Any?) -> Int? {
        if let int = value as? Int { return int }
        if let double = value as? Double, double == double.rounded() { return Int(double) }
        if let number = value as? NSNumber, !JSONValue.isBoolean(number) { return number.intValue }
        if let text = value as? String { return Int(text) }
        return nil
    }

    private static func double(_ value: Any?) -> Double? {
        if let double = value as? Double { return double }
        if let int = value as? Int { return Double(int) }
        if let number = value as? NSNumber, !JSONValue.isBoolean(number) { return number.doubleValue }
        if let text = value as? String { return Double(text) }
        return nil
    }
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
