import AppKit
import Foundation
import PresentationCore

extension Engine {
    /// Generated motion draws only when nothing else owns the background layer.
    var motionBackgroundActive: Bool {
        liveBackgroundPath() == nil && !cleared.contains(.background) && catalog.solidBackground != true
    }

    private var liveSlideID: String? {
        plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].id.uuidString : nil
    }

    private var liveItemIndex: Int? {
        plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemIndex : nil
    }

    /// Removes the image or video background from the live slide and its item, so a color or motion look shows.
    private func removeLiveMediaBackground() {
        var next = catalog
        if let slideID = liveSlideID { next.slideMedia?[slideID] = nil }
        if let item = liveItemIndex, next.order.indices.contains(item) { next.order[item].mediaPath = nil }
        catalog = next
    }

    private func saveCatalogQuietly() {
        try? SongCatalogStore.save(catalog)
    }

    /// One click on a tile in the Background / Media panel puts that background live.
    func chooseBackgroundTile(_ tileID: String) {
        cleared.remove(.background)
        if tileID.hasPrefix("color:") {
            let id = String(tileID.dropFirst("color:".count))
            guard catalog.backgrounds.contains(where: { $0.id == id }) else { return }
            removeLiveMediaBackground()
            var next = catalog
            next.activeBackgroundID = id
            next.solidBackground = true
            catalog = next
            applyCatalogBackground()
            saveCatalogQuietly()
        } else if tileID.hasPrefix("motion:") {
            let look = String(tileID.dropFirst("motion:".count))
            removeLiveMediaBackground()
            var next = catalog
            next.solidBackground = false
            catalog = next
            setMotion(look: look, speed: MotionResolver.current(catalog: catalog, itemIndex: liveItemIndex).speed, scope: "item")
            saveCatalogQuietly()
        } else if tileID.hasPrefix("media:") {
            let id = String(tileID.dropFirst("media:".count))
            guard liveItemIndex != nil || liveSlideID != nil else {
                statusLine = "Add a slide to the service before using a media background."
                return
            }
            do {
                _ = try mediaLibrary.setBackground(itemID: id, orderIndex: liveItemIndex, slideID: liveSlideID)
            } catch {
                statusLine = error.localizedDescription
                return
            }
        }
        statusLine = BackgroundLayerPanel.liveLabel(backgroundLayerState())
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
                thumbnailPath: thumb
            )
        }
    }

    func backgroundLayerState() -> BackgroundLayerState {
        let path = liveBackgroundPath()
        let mediaItem = path.flatMap { p in backgroundMediaChoices().first { $0.path == p } }
        let itemIndex = liveItemIndex
        let motion = MotionResolver.current(catalog: catalog, itemIndex: itemIndex)
        let color = catalog.activeBackground
        return BackgroundLayerState(
            cleared: cleared.contains(.background),
            mediaPath: path,
            mediaName: mediaItem?.name,
            mediaIsVideo: mediaItem?.isVideo ?? (path.map(MediaKind.isVideo) ?? false),
            solidColor: catalog.solidBackground == true,
            colorName: color?.name,
            colorID: color?.id,
            motionName: MotionLibrary.info(motion.look).name,
            motionID: motion.look
        )
    }

    func backgroundLayerTiles() -> [BackgroundChoiceTile] {
        BackgroundLayerPanel.tiles(
            state: backgroundLayerState(),
            colors: catalog.backgrounds,
            motionLooks: MotionLibrary.looks.map { (id: $0.id, name: $0.name, top: $0.primary, bottom: $0.secondary) },
            media: backgroundMediaChoices()
        )
    }

    func layerStatuses() -> [OperatorLayerStatus] {
        BackgroundLayerPanel.layerStatuses(
            background: backgroundLayerState(),
            slideCleared: cleared.contains(.slide),
            hasSlide: !plan.slides.isEmpty,
            logoShowing: showingLogo
        )
    }
}
