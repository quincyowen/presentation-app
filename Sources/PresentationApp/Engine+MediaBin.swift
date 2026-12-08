import AppKit
import Foundation
import PresentationCore

extension Engine {
    private var liveSlideID: String? {
        plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].id.uuidString : nil
    }

    private var liveItemIndex: Int? {
        plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemIndex : nil
    }

    /// One click on a tile in the Media Bin puts that background live on every output.
    func chooseMediaBinTile(_ tileID: String) {
        let choices = backgroundMediaChoices()
        if tileID.hasPrefix("media:"), liveItemIndex == nil, liveSlideID == nil {
            statusLine = "Add a slide to the service before using a media background."
            return
        }
        guard let next = BackgroundResolver.choosing(
            tileID: tileID,
            catalog: catalog,
            itemIndex: liveItemIndex,
            slideID: liveSlideID,
            mediaPath: { id in choices.first { $0.id == id }?.path }
        ) else {
            statusLine = "That background is not available."
            return
        }
        catalog = next
        try? SongCatalogStore.save(catalog)
        cleared.remove(.background)
        applyCatalogBackground()
        statusLine = MediaBinPanel.liveLabel(backgroundLayerState())
        publishSnapshot()
        objectWillChange.send()
    }

    func backgroundMediaChoices() -> [BackgroundMediaChoice] {
        let root = mediaLibrary.store.root
        return bin.items.filter(\.canBeBackground).map { item in
            let thumb = item.thumbnailRelativePath.map { root.appendingPathComponent($0).path }
            return BackgroundMediaChoice(
                id: item.id,
                name: item.name,
                path: mediaLibrary.fileURL(for: item).path,
                isVideo: item.kind == .video,
                thumbnailPath: thumb,
                behavior: item.settings.behavior
            )
        }
    }

    func backgroundLayerState() -> BackgroundLayerState {
        let live = liveBackground()
        let choices = backgroundMediaChoices()
        let media = live.mediaPath.flatMap { p in choices.first { $0.path == p } }
        var colorID: String?
        var colorName: String?
        if case .color(let id) = live.source {
            colorID = id
            colorName = BackgroundResolver.colors(in: catalog).first { $0.id == id }?.name
        }
        return BackgroundLayerState(
            cleared: live.source == .none,
            mediaPath: live.mediaPath,
            mediaName: media?.name,
            mediaIsVideo: live.isVideo,
            colorName: colorName,
            colorID: colorID
        )
    }

    func mediaBinTiles() -> [MediaBinTile] {
        MediaBinPanel.tiles(
            state: backgroundLayerState(),
            colors: BackgroundResolver.colors(in: catalog),
            media: backgroundMediaChoices()
        )
    }

    func layerStatuses() -> [OperatorLayerStatus] {
        MediaBinPanel.layerStatuses(
            background: backgroundLayerState(),
            slideCleared: cleared.contains(.slide),
            hasSlide: !plan.slides.isEmpty,
            logoShowing: showingLogo
        )
    }

    /// Right-click settings from the Media Bin. Re-renders so Behavior shows at once.
    func updateMediaBinItem(_ id: String, _ patch: MediaSettingsPatch) {
        do {
            let item = try mediaLibrary.updateSettings(id: id, patch: patch)
            statusLine = "\(item.name): \(item.settings.behavior.title), \(item.settings.scale.title)\(item.kind == .video ? (item.settings.loop ? ", loops" : ", plays once") : "")."
        } catch {
            statusLine = error.localizedDescription
        }
        publishSnapshot()
        objectWillChange.send()
    }

    func renameMediaBinItem(_ id: String, to name: String) {
        do { _ = try mediaLibrary.rename(itemID: id, name: name) } catch { statusLine = error.localizedDescription }
        objectWillChange.send()
    }

    func removeFromMediaBin(_ id: String) {
        do {
            try mediaLibrary.remove(itemID: id)
            statusLine = "Removed from the Media Bin."
        } catch {
            statusLine = error.localizedDescription
        }
        publishSnapshot()
        objectWillChange.send()
    }

    /// Imports files or folders chosen with the picker or dropped on the Media Bin. Returns how many files came in.
    @discardableResult
    func importIntoMediaBin(urls: [URL]) -> Int {
        let before = mediaLibrary.snapshot().items.count
        importMedia(urls: urls)
        return max(0, mediaLibrary.snapshot().items.count - before)
    }
}
