import Foundation
import PresentationCore

extension Engine {
    func wireMediaLibrary() {
        mediaLibrary.allowImport = { [weak self] in self?.sundayLock != true }
        mediaLibrary.onChanged = { [weak self] in self?.mediaBinChanged() }
        mediaLibrary.onBackground = { [weak self] assignment in self?.applyMediaAssignment(assignment) }
        mediaLibrary.onLogo = { [weak self] state in self?.showLogoState(state) }
    }

    func mediaBinChanged() {
        onMain {
            self.bin = self.mediaLibrary.snapshot()
            self.syncCatalogMedia()
        }
    }

    func syncCatalogMedia() {
        var next = catalog
        let current = mediaLibrary.snapshot()
        next.media = current.items.map { item in
            MediaAsset(id: item.id, name: item.name, path: self.mediaLibrary.fileURL(for: item).path, kind: item.kind.rawValue)
        }
        if let logo = current.logos.active {
            next.logoPath = mediaLibrary.fileURL(for: logo).path
        }
        catalog = next
        try? SongCatalogStore.save(catalog)
    }

    func applyMediaAssignment(_ assignment: MediaAssignment) {
        onMain {
            if let index = assignment.orderIndex {
                self.assignMedia(path: assignment.path, toItem: index)
            }
            if let slide = assignment.slideID,
               let index = self.plan.slides.firstIndex(where: { $0.id.uuidString == slide }) {
                self.assignMedia(path: assignment.path, toSlide: index)
            }
            self.cleared.remove(.background)
            let muted = assignment.kind == "video" ? "Video background is muted." : "Background set."
            self.statusLine = muted
            self.publishSnapshot()
        }
    }

    func showLogoState(_ state: LogoLayerState) {
        onMain {
            if let logo = state.active {
                var next = self.catalog
                next.logoPath = self.mediaLibrary.fileURL(for: logo).path
                self.catalog = next
                try? SongCatalogStore.save(self.catalog)
            }
            let placement = state.active?.placement ?? .legacyCenter
            let fade = state.visible ? placement.fadeIn : placement.fadeOut
            self.transitions[.overlay] = TransitionHook(kind: fade > 0.01 ? .dissolve : .cut, duration: fade)
            if state.visible, !self.showingLogo {
                self.mutate(slideChanged: true) { $0.showLogo() }
            } else if !state.visible, self.showingLogo {
                self.mutate(slideChanged: true) { $0.hideLogo() }
            } else {
                self.publishSnapshot()
                self.broadcast()
            }
        }
    }

    func toggleLogo() {
        let state = mediaLibrary.toggleLogo(notify: false)
        showLogoState(state)
    }

    func useLogoPreset(_ name: String) {
        do {
            _ = try mediaLibrary.setLogoPreset(name)
        } catch {
            statusLine = error.localizedDescription
        }
    }

    func useLogo(_ id: String) {
        do {
            _ = try mediaLibrary.selectLogo(id: id)
            statusLine = "Logo selected."
        } catch {
            statusLine = error.localizedDescription
        }
    }

    func liveMediaItem() -> MediaItem? {
        guard let path = liveBackgroundPath() else { return nil }
        return mediaLibrary.item(atPath: path)
    }

    var logoPlacement: LogoPlacement {
        mediaLibrary.snapshot().logos.active?.placement ?? .legacyCenter
    }
}
