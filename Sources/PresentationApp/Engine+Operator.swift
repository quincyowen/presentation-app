import AppKit
import Foundation
import PresentationCore

struct ServiceCheck: Identifiable, Equatable {
    var id: String
    var title: String
    var ok: Bool
    var detail: String
}

struct SundayLockRecord: Codable {
    var enabled: Bool
}

extension Engine {
    var library: LibraryLayout { activeLibrary() }

    func bootstrapOperator() {
        if let data = try? Data(contentsOf: home.appendingPathComponent("Library/current-workspace.json")),
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: String],
           let slug = object["slug"], let safe = SafePath.storageID(slug) {
            workspaceSlug = safe
        }
        do { try library.prepare() } catch {
            statusLine = error.localizedDescription
        }
        if let data = try? Data(contentsOf: library.sundayLockFile),
           let record = try? JSONDecoder().decode(SundayLockRecord.self, from: data) {
            sundayLock = record.enabled
        }
        refreshBibleNames()
        if let cached = try? PlanningBundle.loadCached(library: library, linesPerSlide: linesPerSlide), !cached.plan.slides.isEmpty {
            plan = cached.plan
        } else if let url = Bundle.module.url(forResource: "sample-service", withExtension: "json", subdirectory: "Resources")
                    ?? Bundle.module.url(forResource: "sample-service", withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let loaded = try? PlanningBundle.load(data: data, linesPerSlide: linesPerSlide, library: library) {
            plan = loaded.plan
        }
        restoreLiveStateIfNeeded()
        loadSavedWorkspace()
        loadOperatorCatalog()
        operatorReady = true
        refreshChecklist()
    }

    func importFiles(_ urls: [URL]) {
        if sundayLock {
            statusLine = "Sunday lock is on. Imports wait until the lock is off."
            return
        }
        for url in urls {
            let ext = url.pathExtension.lowercased()
            do {
                switch SlideImportPlan.choose(fileExtension: ext) {
                case .powerpoint:
                    let pages = try OfficeImport.pptx(url: url, library: library, includeBackground: powerpointKeepsPictures)
                    appendImported(pages, label: "Imported \(pages.count) PowerPoint slides.")
                    continue
                case .keynoteExportRequired:
                    throw OfficeImportError.unreadable(SlideImportPlan.keynoteSkipped)
                case .pdfPages:
                    let pages = try PDFSlides.importFile(url: url, library: library)
                    var next = pages
                    for index in next.indices { next[index].itemIndex = (plan.slides.map(\.itemIndex).max() ?? -1) + 1 }
                    appendImported(next, label: "Imported \(pages.count) PDF pages.")
                    continue
                case .other:
                    break
                }
                if ext == "xml" {
                    let bible = try BibleLibrary.importXML(data: Data(contentsOf: url), into: library)
                    refreshBibleNames()
                    statusLine = "Imported \(bible.name) (\(bible.verses.count) verses). KJV, WEB, and ASV stay available."
                } else if ext == "json" {
                    let loaded = try PlanningBundle.load(data: Data(contentsOf: url), linesPerSlide: linesPerSlide, library: library)
                    catalogOwnsService = false
                    plan = loaded.plan
                    liveIndex = 0
                    previewIndex = min(1, max(0, plan.slides.count - 1))
                    statusLine = "Loaded \(loaded.plan.title) offline (\(loaded.songCount) songs)."
                    publishSnapshot()
                } else {
                    statusLine = "Drop a Planning bundle (.json), a Bible (.xml), or sermon slides (.pdf)."
                }
            } catch {
                statusLine = error.localizedDescription
            }
        }
        refreshChecklist()
    }

    func appendImported(_ slides: [PlanSlide], label: String) {
        var next = slides
        let itemIndex = (plan.slides.map(\.itemIndex).max() ?? -1) + 1
        for index in next.indices { next[index].itemIndex = itemIndex }
        plan.slides.append(contentsOf: next)
        if let first = plan.slides.indices.last {
            go(to: first - next.count + 1)
        }
        statusLine = label
    }

    func showScripture(_ raw: String, translation: String? = nil, maxLines: Int? = nil, maxCharacters: Int? = nil) throws {
        let chosen = translation?.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = (chosen?.isEmpty == false ? chosen : nil) ?? scriptureTranslation
        let itemID = UUID()
        let itemIndex = (plan.slides.map(\.itemIndex).max() ?? -1) + 1
        let slides = try ScripturePassages.slides(
            reference: raw,
            translation: name,
            maxLines: maxLines ?? linesPerSlide,
            maxCharacters: maxCharacters ?? scriptureMaxCharacters,
            itemID: itemID,
            itemIndex: itemIndex
        )
        plan.slides.append(contentsOf: slides)
        go(to: plan.slides.count - slides.count)
        statusLine = slides.first?.itemTitle ?? raw
    }

    func refreshBibleNames() {
        var names = ScripturePassages.names()
        let bundled = Set(names.compactMap { $0.split(separator: " ").first }.map(String.init))
        for bible in BibleLibrary.loadAll(library: library) where !bundled.contains(bible.abbreviation.uppercased()) {
            names.append("\(bible.abbreviation) — \(bible.name)")
        }
        bibleNames = names
    }

    func goToItem(_ index: Int) {
        guard let slideIndex = plan.slides.firstIndex(where: { $0.itemIndex == index }) else { return }
        go(to: slideIndex)
    }

    func applyLook(_ name: String) throws {
        guard let output = outputs.first(where: { $0.kind == .ndiFull && !$0.includeAlpha }) ?? outputs.first else { return }
        try apply(preset: name, to: output.id)
        statusLine = "Program is using the \(name) preset."
    }

    func setSundayLock(_ enabled: Bool) {
        sundayLock = enabled
        try? AtomicFile.write(SundayLockRecord(enabled: enabled), to: library.sundayLockFile)
        statusLine = enabled ? "Sunday lock is on. Setup changes are frozen." : "Sunday lock is off."
        refreshChecklist()
    }

    func openResources() {
        let url = Bundle.module.url(forResource: "Resources", withExtension: "html", subdirectory: "Resources")
            ?? Bundle.module.url(forResource: "Resources", withExtension: "html")
        if let url { NSWorkspace.shared.open(url) }
    }

    func apiGoToItem(_ index: Int) { onMain { self.goToItem(index) } }
    func apiStepItem(_ step: Int) -> Bool {
        onMain {
            guard plan.slides.indices.contains(liveIndex) else { return false }
            let count = (plan.slides.map(\.itemIndex).max() ?? -1) + 1
            guard let target = ItemStep.target(current: plan.slides[liveIndex].itemIndex, step: step, count: count),
                  plan.slides.contains(where: { $0.itemIndex == target }) else { return false }
            goToItem(target)
            return true
        }
    }
    func apiGoToSection(_ name: String) -> Bool {
        onMain {
            guard plan.slides.indices.contains(liveIndex) else { return false }
            let item = plan.slides[liveIndex].itemIndex
            let indices = plan.slides.indices.filter { plan.slides[$0].itemIndex == item }
            guard let hit = SectionMatch.firstIndex(of: name, in: indices.map { plan.slides[$0].sectionLabel }) else { return false }
            go(to: indices[hit])
            return true
        }
    }
    func apiBibles() -> [[String: Any]] { ScripturePassages.bibles() }
    func apiLookupScripture(reference: String, translation: String?, maxLines: Int?, maxCharacters: Int?) throws -> [String: Any] {
        try onMain {
            try ScripturePassages.lookup(
                reference: reference,
                translation: translation ?? scriptureTranslation,
                maxLines: maxLines ?? linesPerSlide,
                maxCharacters: maxCharacters ?? scriptureMaxCharacters
            )
        }
    }
    func apiSearchScripture(query: String, translation: String?, limit: Int?) throws -> [String: Any] {
        let chosen = translation ?? onMain { scriptureTranslation }
        return try ScripturePassages.search(query: query, translation: chosen, limit: limit ?? 25)
    }
    func apiShowScripture(reference: String, translation: String?, maxLines: Int?, maxCharacters: Int?) throws {
        try onMain { try self.showScripture(reference, translation: translation, maxLines: maxLines, maxCharacters: maxCharacters) }
    }
    func apiPickLook(_ name: String) throws { try onMain { try self.applyLook(name) } }
    func apiSetSundayLock(_ enabled: Bool) { onMain { self.setSundayLock(enabled) } }
    func apiChecklist() -> [[String: Any]] {
        onMain { self.checklist.map { ["id": $0.id, "title": $0.title, "ok": $0.ok, "detail": $0.detail] } }
    }
    func apiImportFile(_ path: String) throws {
        guard let url = SafePath.importFile(path) else {
            throw PluginError.unavailable("Import a .json, .xml, .pdf, .pptx, or .key file from your home folder, a temporary folder, or an external drive.")
        }
        try onMain {
            guard FileManager.default.fileExists(atPath: url.path) else {
                throw PluginError.unavailable("No file at \(path)")
            }
            self.importFiles([url])
            if self.statusLine.contains("could not") || self.statusLine.contains("did not") || self.statusLine.contains("Drop a") || self.statusLine.contains("not a") {
                throw PluginError.unavailable(self.statusLine)
            }
        }
    }

    func refuseIfSundayLocked() throws {
        if sundayLock {
            throw PluginError.unavailable("Sunday lock is on. Turn it off before changing setup.")
        }
    }

    func refreshChecklist() {
        var items: [ServiceCheck] = []
        items.append(ServiceCheck(id: "plan", title: "Service loaded", ok: !plan.slides.isEmpty, detail: plan.slides.isEmpty ? "Import a Planning App bundle." : "\(plan.title), \(plan.slides.count) slides, stored on disk."))
        let ndi = outputs.filter { $0.kind == .ndiFull && $0.enabled }
        items.append(ServiceCheck(id: "outputs", title: "Outputs", ok: !ndi.isEmpty, detail: ndi.isEmpty ? "Add at least a Main NDI output." : ndi.map(\.name).joined(separator: ", ")))
        let connected = ndi.filter { (stats.outputs[$0.id]?.connections ?? 0) > 0 }
        items.append(ServiceCheck(id: "receivers", title: "NDI receivers", ok: !ndi.isEmpty && connected.count == ndi.count, detail: ndi.isEmpty ? "No NDI outputs." : "\(connected.count) of \(ndi.count) outputs have a receiver."))
        items.append(ServiceCheck(id: "network", title: "Local Network permission", ok: networkWarning.isEmpty, detail: networkWarning.isEmpty ? "This Mac can see its own NDI sources." : networkWarning))
        let hasBible = !bibleNames.isEmpty
        let scriptureIsOnlyAReference = plan.slides.contains { $0.itemType == .scripture && $0.lines.joined(separator: " ").count < 40 }
        items.append(ServiceCheck(id: "bible", title: "Bible", ok: hasBible || !scriptureIsOnlyAReference, detail: hasBible ? bibleNames.joined(separator: ", ") : "No Bible imported. Scripture already written into the plan still shows. Resources lists free downloads."))
        let fontOK = NSFont(name: "Helvetica Neue", size: 12) != nil
        items.append(ServiceCheck(id: "font", title: "Style font", ok: fontOK, detail: fontOK ? "Helvetica Neue is installed." : "Helvetica Neue is missing. Slides fall back to the system font."))
        items.append(ServiceCheck(id: "lock", title: "Sunday lock", ok: sundayLock, detail: sundayLock ? "Setup changes are frozen." : "Off. Turn it on once the service is ready."))
        checklist = items
    }

    func noteNetworkPermission() {
        guard Date().timeIntervalSince(launchedAt) > 8 else { return }
        let wanted = outputs.filter { $0.kind == .ndiFull && $0.enabled }.map(\.ndiSourceName)
        guard !wanted.isEmpty else { networkWarning = ""; return }
        let visible = sources.map { cString($0.name) }
        let missing = wanted.filter { name in !visible.contains { $0.contains("(\(name))") || $0 == name } }
        networkWarning = missing.isEmpty ? "" : "NDI sources on this Mac are not visible (\(missing.joined(separator: ", "))). macOS may have dropped Local Network permission. System Settings → Privacy & Security → Local Network."
    }

    func persistLiveState(cleanShutdown: Bool) {
        let state = PersistedLiveState(
            planID: plan.id,
            planTitle: plan.title,
            liveIndex: liveIndex,
            previewIndex: previewIndex,
            itemIndex: plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemIndex : 0,
            cleared: cleared.map(\.rawValue).sorted(),
            announcement: announcement,
            overlay: overlay,
            message: message,
            maskEnabled: maskEnabled,
            activePreset: outputs.first?.presetName ?? "",
            cleanShutdown: cleanShutdown
        )
        try? AtomicFile.write(state, to: library.liveStateFile)
    }

    func restoreLiveStateIfNeeded() {
        guard let data = try? Data(contentsOf: library.liveStateFile),
              let state = try? JSONDecoder().decode(PersistedLiveState.self, from: data),
              !state.cleanShutdown,
              state.planTitle == plan.title || state.planID == plan.id else { return }
        if plan.slides.indices.contains(state.liveIndex) {
            liveIndex = state.liveIndex
            previewIndex = min(state.previewIndex, plan.slides.count - 1)
            cleared = Set(state.cleared.compactMap(LayerKind.init(rawValue:)))
            announcement = state.announcement
            overlay = state.overlay
            message = state.message
            maskEnabled = state.maskEnabled
            recoveredNote = "Restored the last live slide after a restart."
            statusLine = recoveredNote
        }
    }
}
