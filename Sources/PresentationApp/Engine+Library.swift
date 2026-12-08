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

    func saveSong(existingID: String?, title: String, author: String, lyrics: String, ccli: String? = nil, reflow: Bool? = nil) -> String? {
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
            lyricRules: reflow == true ? Reflow.rulesText : (reflow == false && previous?.usesReflow == true ? nil : previous?.lyricRules),
            motion: previous?.motion,
            ccli: SongArrangement.ccli(ccli ?? "")
        ))
        catalog = next
        persistCatalog(status: "Saved \(trimmedTitle).")
        return id
    }

    /// Imports song files. Each becomes a Reflow song with its slide breaks and no punctuation. Returns the last id.
    @discardableResult
    func importSongFiles(urls: [URL]) -> String? {
        if sundayLock {
            statusLine = "Sunday lock is on. Song imports wait until the lock is off."
            return nil
        }
        var next = catalog
        var lastID: String?
        var done: [String] = []
        var failed: [String] = []
        for url in urls {
            do {
                let song = try SongFileImport.importFile(url)
                let id = UUID().uuidString
                next.upsert(CatalogSong(
                    id: id,
                    title: song.title.isEmpty ? url.deletingPathExtension().lastPathComponent : song.title,
                    author: song.author,
                    lyrics: song.lyrics,
                    lyricRules: Reflow.rulesText,
                    ccli: song.ccli.isEmpty ? nil : song.ccli
                ))
                lastID = id
                done.append("\(song.title) (\(song.slideCount) slides)")
            } catch {
                failed.append(url.lastPathComponent)
            }
        }
        catalog = next
        let status = (done.isEmpty ? "" : "Imported \(done.joined(separator: ", ")).") + (failed.isEmpty ? "" : " Could not read \(failed.joined(separator: ", ")).")
        persistCatalog(status: status.trimmingCharacters(in: .whitespaces))
        return lastID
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
        chooseBackgroundTile("color:\(id)")
    }

    func applyCatalogBackground() {
        let colors = liveBackground()
        styles.screenColor = colors.top
        styles.backgroundColor = colors.bottom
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
