import Foundation
import PresentationCore

extension Engine {
    func loadOperatorCatalog() {
        do {
            catalog = try SongCatalogStore.loadOrSeed()
        } catch {
            catalog = DemoContent.catalog()
            statusLine = "Could not read the song library. Showing the sample service in memory."
        }
        let built = CatalogPlan.make(from: catalog)
        guard !built.slides.isEmpty else { return }
        plan = built
        catalogOwnsService = true
        liveIndex = 0
        previewIndex = min(1, max(0, built.slides.count - 1))
        applyCatalogBackground()
        if !statusLine.hasPrefix("Could not") {
            statusLine = "\(built.title) is ready."
        }
        restoreLiveStateIfNeeded()
    }

    func saveSong(existingID: String?, title: String, author: String, lyrics: String, ccli: String? = nil) -> String? {
        if sundayLock {
            statusLine = "Sunday lock is on. Song edits wait until the lock is off."
            return nil
        }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            statusLine = "Give the song a title."
            return nil
        }
        let trimmedID = existingID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let id = trimmedID.isEmpty ? UUID().uuidString : trimmedID
        var next = catalog
        let previous = next.songs.first { $0.id == id }
        next.upsert(CatalogSong(
            id: id,
            title: trimmedTitle,
            author: author.trimmingCharacters(in: .whitespacesAndNewlines),
            lyrics: lyrics,
            lyricRules: previous?.lyricRules,
            motion: previous?.motion,
            ccli: SongArrangement.ccli(ccli ?? "")
        ))
        catalog = next
        persistCatalog(status: "Saved \(trimmedTitle).")
        return id
    }

    func deleteSong(id: String) {
        if sundayLock {
            statusLine = "Sunday lock is on. Song edits wait until the lock is off."
            return
        }
        var next = catalog
        let name = next.songs.first { $0.id == id }?.title ?? "Song"
        next.deleteSong(id: id)
        catalog = next
        persistCatalog(status: "Deleted \(name).")
    }

    func addSongToService(id: String) {
        if sundayLock {
            statusLine = "Sunday lock is on. The service order stays as it is."
            return
        }
        var next = catalog
        guard next.songs.contains(where: { $0.id == id }) else { return }
        next.addSongToOrder(songID: id)
        catalog = next
        persistCatalog(status: "Added the song to the service.")
    }

    func removeFromService(id: String) {
        if sundayLock {
            statusLine = "Sunday lock is on. The service order stays as it is."
            return
        }
        var next = catalog
        next.removeOrderItem(id: id)
        catalog = next
        persistCatalog(status: "Removed that item from the service.")
    }

    func selectBackground(id: String) {
        guard catalog.backgrounds.contains(where: { $0.id == id }) else { return }
        var next = catalog
        next.activeBackgroundID = id
        catalog = next
        do {
            try SongCatalogStore.save(catalog)
        } catch {
            statusLine = error.localizedDescription
        }
        applyCatalogBackground()
        publishSnapshot()
        if let name = catalog.activeBackground?.name {
            statusLine = "Background is \(name)."
        }
    }

    func applyCatalogBackground() {
        guard let background = catalog.activeBackground else { return }
        styles.backgroundColor = background.bottom
        styles.screenColor = background.top
    }

    private func persistCatalog(status: String) {
        do {
            try SongCatalogStore.save(catalog)
            statusLine = status
        } catch {
            statusLine = error.localizedDescription
        }
        rebuildPlanFromCatalog()
    }

    func rebuildPlanFromCatalog() {
        let title = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemTitle : nil
        let section = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].sectionLabel : nil
        plan = CatalogPlan.make(from: catalog)
        if plan.slides.isEmpty {
            liveIndex = 0
            previewIndex = 0
        } else if let title, let index = plan.slides.firstIndex(where: { $0.itemTitle == title && $0.sectionLabel == section }) {
            liveIndex = index
        } else if let title, let index = plan.slides.firstIndex(where: { $0.itemTitle == title }) {
            liveIndex = index
        } else {
            liveIndex = min(liveIndex, plan.slides.count - 1)
        }
        previewIndex = min(liveIndex + 1, max(0, plan.slides.count - 1))
        showingLogo = false
        applyCatalogBackground()
        publishSnapshot()
        broadcast()
    }
}
