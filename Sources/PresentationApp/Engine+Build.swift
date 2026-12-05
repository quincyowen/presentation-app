import AppKit
import Foundation
import PresentationCore

extension Engine {
    func activeLibrary() -> LibraryLayout {
        var layout = LibraryLayout(root: home.appendingPathComponent("Library"), workspaceSlug: workspaceSlug)
        if let record = try? JSONDecoder().decode(WorkspaceRecord.self, from: Data(contentsOf: layout.workspaceFile)),
           let folder = record.cloudFolder, let safe = SafePath.cloudFolder(folder) {
            layout.workspaceDirectoryOverride = safe
        }
        return layout
    }

    func refreshBuildLists() {
        let library = activeLibrary()
        editableSongs = PlanEditor.songs(in: library)
        editableItems = PlanEditor.items(in: library)
        if let record = try? JSONDecoder().decode(WorkspaceRecord.self, from: Data(contentsOf: library.workspaceFile)) {
            cloudFolder = record.cloudFolder ?? ""
        }
        sourceNotes = PlanSourceRegistry.all(planningAppURL: planningAppURL, planningCenter: loadPlanningCenter()).map { "\($0.displayName): \($0.describe())" }
        planningCenterConnected = loadPlanningCenter().accessToken != nil
    }

    func switchWorkspace(to slug: String) {
        guard !sundayLock else { statusLine = "Sunday lock is on. Workspaces stay put until the lock is off."; return }
        guard let slug = SafePath.storageID(slug) else {
            statusLine = "That workspace name is not allowed."
            return
        }
        workspaceSlug = slug
        let library = LibraryLayout(root: home.appendingPathComponent("Library"), workspaceSlug: slug)
        try? library.prepare()
        try? AtomicFile.write(["slug": slug], to: home.appendingPathComponent("Library/current-workspace.json"))
        if let cached = try? PlanningBundle.loadCached(library: library, linesPerSlide: linesPerSlide), !cached.plan.slides.isEmpty {
            plan = cached.plan
        } else {
            plan = ServicePlan(id: "", organizationName: WorkspaceCatalog.name(for: slug), title: WorkspaceCatalog.name(for: slug), slides: [])
        }
        liveIndex = 0
        previewIndex = min(1, max(0, plan.slides.count - 1))
        pendingChanges = []
        startFolderWatch()
        refreshBuildLists()
        publishSnapshot()
        statusLine = "Workspace: \(WorkspaceCatalog.name(for: slug))"
    }

    func chooseCloudFolder(_ path: String) {
        guard !sundayLock else { statusLine = "Sunday lock is on."; return }
        let library = LibraryLayout(root: home.appendingPathComponent("Library"), workspaceSlug: workspaceSlug)
        try? library.prepare()
        var record = (try? JSONDecoder().decode(WorkspaceRecord.self, from: Data(contentsOf: library.workspaceFile)))
            ?? WorkspaceRecord(slug: workspaceSlug, name: WorkspaceCatalog.name(for: workspaceSlug), cloudFolder: nil)
        if path.isEmpty {
            record.cloudFolder = nil
        } else if let folder = SafePath.cloudFolder(path) {
            record.cloudFolder = folder.path
        } else {
            statusLine = "Choose a folder inside your home directory, /tmp, or an external drive."
            return
        }
        try? AtomicFile.write(record, to: library.workspaceFile)
        cloudFolder = record.cloudFolder ?? ""
        if let saved = record.cloudFolder {
            let folder = URL(fileURLWithPath: saved)
            try? FileManager.default.createDirectory(at: folder.appendingPathComponent("songs"), withIntermediateDirectories: true)
            try? FileManager.default.createDirectory(at: folder.appendingPathComponent("plans"), withIntermediateDirectories: true)
        }
        startFolderWatch()
        statusLine = record.cloudFolder == nil ? "This workspace is local only." : "Watching \(record.cloudFolder ?? ""). Changes to the live item wait for you."
    }

    func saveSongDraft(_ song: EditableSong) {
        guard !sundayLock else { statusLine = "Sunday lock is on."; return }
        do {
            try PlanEditor.saveSong(song, library: activeLibrary())
            reloadFromLibrary()
            statusLine = "Saved \(song.title). Slide breaks are kept with this chart."
        } catch {
            statusLine = error.localizedDescription
        }
    }

    func addPlanItem(title: String, type: String) {
        guard !sundayLock else { statusLine = "Sunday lock is on."; return }
        do {
            try PlanEditor.addItem(title: title, type: type, library: activeLibrary())
            reloadFromLibrary()
        } catch { statusLine = error.localizedDescription }
    }

    func deletePlanItem(id: String) {
        guard !sundayLock else { statusLine = "Sunday lock is on."; return }
        do {
            try PlanEditor.deleteItem(id: id, library: activeLibrary())
            reloadFromLibrary()
        } catch { statusLine = error.localizedDescription }
    }

    func movePlanItem(id: String, direction: Int) {
        guard !sundayLock else { statusLine = "Sunday lock is on."; return }
        do {
            try PlanEditor.moveItem(id: id, direction: direction, library: activeLibrary())
            reloadFromLibrary()
        } catch { statusLine = error.localizedDescription }
    }

    func saveStyles() {
        guard !sundayLock else { statusLine = "Sunday lock is on."; return }
        try? AtomicFile.write(styles, to: activeLibrary().stylesFile)
        publishSnapshot()
        statusLine = "Styles saved for this workspace."
    }

    func exportServicePDF(to path: String) throws {
        guard let url = SafePath.exportPDF(path) else {
            throw PluginError.unavailable("Export the PDF into your home folder, a temporary folder, or an external drive.")
        }
        try ServicePDFExport.export(plan: plan, to: url)
        statusLine = "Exported \(plan.slides.count) pages to \(url.path)"
    }

    func syncPlanningApp() {
        let source = PlanningAppSource(baseURL: planningAppURL)
        guard let url = source.exportURL(updatedSince: lastPlanningSync) else {
            statusLine = "Enter the Planning App address first. The copy on disk is unchanged."
            return
        }
        let task = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    self.statusLine = "Planning App is offline (\(error.localizedDescription)). Sunday still uses the saved copy."
                    return
                }
                guard let data else { return }
                do {
                    let loaded = try PlanningBundle.load(data: data, linesPerSlide: self.linesPerSlide, library: self.activeLibrary())
                    self.plan = loaded.plan
                    self.lastPlanningSync = ISO8601DateFormatter().string(from: Date())
                    self.liveIndex = 0
                    self.previewIndex = min(1, max(0, self.plan.slides.count - 1))
                    self.publishSnapshot()
                    self.refreshBuildLists()
                    self.statusLine = "Planning App synced. \(loaded.songCount) songs are on disk."
                } catch {
                    self.statusLine = error.localizedDescription
                }
            }
        }
        task.resume()
    }

    func connectPlanningCenter() {
        let credentials = loadPlanningCenter()
        guard !credentials.clientID.isEmpty else {
            statusLine = "Enter the Planning Center client id and secret first."
            return
        }
        let state = UUID().uuidString
        planningCenterExpectedState = state
        guard let url = PlanningCenterAPI.authorizeURL(clientID: credentials.clientID, state: state) else { return }
        listenForPlanningCenterCode()
        NSWorkspace.shared.open(url)
        statusLine = "Sign in with Planning Center in the browser."
    }

    func savePlanningCenter(clientID: String, secret: String) {
        var credentials = loadPlanningCenter()
        credentials.clientID = clientID
        credentials.clientSecret = secret
        try? AtomicFile.write(credentials, to: planningCenterFile())
        refreshBuildLists()
    }

    func syncPlanningCenter() {
        let credentials = loadPlanningCenter()
        guard let token = credentials.accessToken else {
            statusLine = "Planning Center is not connected."
            return
        }
        var request = URLRequest(url: URL(string: "\(PlanningCenterAPI.servicesRoot)/service_types?per_page=10")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        URLSession.shared.dataTask(with: request) { [weak self] data, response, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if let http = response as? HTTPURLResponse, http.statusCode == 401 {
                    self.statusLine = "Planning Center needs a fresh sign-in."
                    return
                }
                guard let data, let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    self.statusLine = "Planning Center did not return service types. The offline copy is unchanged."
                    return
                }
                let types = object["data"] as? [[String: Any]] ?? []
                self.statusLine = types.isEmpty ? "Planning Center connected, and no service types were returned." : "Planning Center connected. \(types.count) service types are visible. Open a plan from Services to import it."
            }
        }.resume()
    }

    func acceptPendingChanges() {
        pendingChanges = []
        reloadFromLibrary()
        statusLine = "Applied the incoming changes."
    }

    func dismissPendingChanges() {
        pendingChanges = []
        statusLine = "Left the live item as it is."
    }

    func importPowerPoint(url: URL, includeBackground: Bool) throws {
        let slides = try OfficeImport.pptx(url: url, library: activeLibrary(), includeBackground: includeBackground)
        appendImported(slides, label: includeBackground ? "Imported PowerPoint with pictures." : "Imported PowerPoint text only, for a lower third.")
    }

    func reloadFromLibrary() {
        if catalogOwnsService {
            refreshBuildLists()
            return
        }
        if let cached = try? PlanningBundle.loadCached(library: activeLibrary(), linesPerSlide: linesPerSlide) {
            plan = cached.plan
            liveIndex = min(liveIndex, max(0, plan.slides.count - 1))
            previewIndex = min(liveIndex + 1, max(0, plan.slides.count - 1))
            publishSnapshot()
        }
        refreshBuildLists()
    }

    func startFolderWatch() {
        watchState.source?.cancel()
        watchState.source = nil
        let library = activeLibrary()
        let watchURL = cloudFolder.isEmpty ? library.workspaceDirectory : URL(fileURLWithPath: cloudFolder)
        guard FileManager.default.fileExists(atPath: watchURL.path) else { return }
        let fd = open(watchURL.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename, .delete], queue: .main)
        source.setEventHandler { [weak self] in self?.ingestFolderChanges() }
        source.setCancelHandler { close(fd) }
        source.resume()
        watchState.source = source
    }

    func ingestFolderChanges() {
        let library = activeLibrary()
        let files = ((try? FileManager.default.contentsOfDirectory(at: library.songsDirectory, includingPropertiesForKeys: nil)) ?? [])
            + ((try? FileManager.default.contentsOfDirectory(at: library.plansDirectory, includingPropertiesForKeys: nil)) ?? [])
        let live = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex] : nil
        var queued = false
        var changed = false
        for file in files where file.pathExtension == "json" {
            let stamp = (try? FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date) ?? .distantPast
            if let seen = watchState.seen[file.path], seen >= stamp { continue }
            watchState.seen[file.path] = stamp
            changed = true
            if LiveChangeGate.affectsLiveItem(fileURL: file, liveItemID: live?.itemID.uuidString, liveSongID: live?.songID) {
                let change = PendingLibraryChange(id: file.path, path: file.path, summary: "\(file.deletingPathExtension().lastPathComponent) changed on another machine.")
                if !pendingChanges.contains(where: { $0.id == change.id }) {
                    pendingChanges.append(change)
                }
                queued = true
            }
        }
        if queued {
            statusLine = "A change to the live item is waiting. Apply it when you are ready."
        } else if changed {
            reloadFromLibrary()
        }
    }

    private func listenForPlanningCenterCode() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let server = socket(AF_INET, SOCK_STREAM, 0)
            guard server >= 0 else { return }
            var address = sockaddr_in()
            address.sin_family = sa_family_t(AF_INET)
            address.sin_port = UInt16(53682).bigEndian
            address.sin_addr.s_addr = inet_addr("127.0.0.1")
            var yes: Int32 = 1
            setsockopt(server, SOL_SOCKET, SO_REUSEADDR, &yes, socklen_t(MemoryLayout.size(ofValue: yes)))
            let bound = withUnsafePointer(to: &address) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(server, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
            }
            guard bound == 0, listen(server, 1) == 0 else { close(server); return }
            let client = accept(server, nil, nil)
            close(server)
            guard client >= 0 else { return }
            var buffer = [UInt8](repeating: 0, count: 2048)
            let count = read(client, &buffer, buffer.count)
            let text = String(bytes: buffer.prefix(max(0, count)), encoding: .utf8) ?? ""
            let response = "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\n\r\nYou can return to Presentation.\n"
            _ = response.withCString { write(client, $0, strlen($0)) }
            close(client)
            guard let request = text.split(separator: "\n").first,
                  let target = request.split(separator: " ").dropFirst().first,
                  let query = target.split(separator: "?").dropFirst().first else { return }
            var params: [String: String] = [:]
            for pair in query.split(separator: "&") {
                let bits = pair.split(separator: "=", maxSplits: 1).map(String.init)
                guard bits.count == 2 else { continue }
                params[bits[0]] = bits[1].removingPercentEncoding ?? bits[1]
            }
            guard let code = params["code"], let state = params["state"],
                  let expected = self?.planningCenterExpectedState, !expected.isEmpty, state == expected else { return }
            self?.exchangePlanningCenter(code: code)
        }
    }

    private func exchangePlanningCenter(code: String) {
        let credentials = loadPlanningCenter()
        var request = URLRequest(url: URL(string: PlanningCenterAPI.tokenRoot)!)
        request.httpMethod = "POST"
        let body = "grant_type=authorization_code&code=\(formEncode(code))&redirect_uri=\(formEncode(PlanningCenterAPI.redirectURI))&client_id=\(formEncode(credentials.clientID))&client_secret=\(formEncode(credentials.clientSecret))"
        request.httpBody = body.data(using: .utf8)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
            guard let self, let data, let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
            var saved = self.loadPlanningCenter()
            saved.accessToken = object["access_token"] as? String
            saved.refreshToken = object["refresh_token"] as? String
            try? AtomicFile.write(saved, to: self.planningCenterFile())
            DispatchQueue.main.async {
                self.planningCenterConnected = saved.accessToken != nil
                self.statusLine = self.planningCenterConnected ? "Planning Center is connected." : "Planning Center did not return a token."
                self.refreshBuildLists()
            }
        }.resume()
    }

    func loadPlanningCenter() -> PlanningCenterCredentials {
        (try? JSONDecoder().decode(PlanningCenterCredentials.self, from: Data(contentsOf: planningCenterFile())))
            ?? PlanningCenterCredentials(clientID: "", clientSecret: "")
    }

    func planningCenterFile() -> URL {
        home.appendingPathComponent("Library/sources/planning-center.json")
    }

    func apiBuildSongs() -> [[String: Any]] {
        onMain { self.editableSongs.map { ["id": $0.id, "title": $0.title, "arrangementID": $0.arrangementID, "linesPerSlide": $0.linesPerSlide, "chartText": $0.chartText] } }
    }
    func apiSaveSong(_ body: [String: Any]) throws {
        try onMain {
            let song = EditableSong(
                id: body["id"] as? String ?? "",
                title: body["title"] as? String ?? "Song",
                arrangementID: body["arrangementID"] as? String ?? "",
                chartText: body["chartText"] as? String ?? "",
                linesPerSlide: body["linesPerSlide"] as? Int ?? 2
            )
            self.saveSongDraft(song)
        }
    }
    func apiAddItem(title: String, type: String) { onMain { self.addPlanItem(title: title, type: type) } }
    func apiDeleteItem(id: String) { onMain { self.deletePlanItem(id: id) } }
    func apiMoveItem(id: String, direction: Int) { onMain { self.movePlanItem(id: id, direction: direction) } }
    func apiSwitchWorkspace(_ slug: String) { onMain { self.switchWorkspace(to: slug) } }
    func apiSyncPlanningApp(_ url: String) { onMain { self.planningAppURL = url; self.syncPlanningApp() } }
    func apiAcceptPending() { onMain { self.acceptPendingChanges() } }
    func apiExportPDF(_ path: String) throws { try onMain { try self.exportServicePDF(to: path) } }

    func loadSavedWorkspace() {
        if let data = try? Data(contentsOf: home.appendingPathComponent("Library/current-workspace.json")),
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: String],
           let slug = object["slug"], let safe = SafePath.storageID(slug) {
            workspaceSlug = safe
        }
        if let styles = try? JSONDecoder().decode(StyleLibrary.self, from: Data(contentsOf: activeLibrary().stylesFile)) {
            self.styles = styles
        }
        refreshBuildLists()
        startFolderWatch()
    }
}

private func formEncode(_ value: String) -> String {
    var allowed = CharacterSet.alphanumerics
    allowed.insert(charactersIn: "-._~")
    return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
}

private var watchStateKey: UInt8 = 0
private var planningSyncKey: UInt8 = 0

final class FolderWatchState {
    var source: DispatchSourceFileSystemObject?
    var seen: [String: Date] = [:]
}

extension Engine {
    var watchState: FolderWatchState {
        if let state = objc_getAssociatedObject(self, &watchStateKey) as? FolderWatchState { return state }
        let state = FolderWatchState()
        objc_setAssociatedObject(self, &watchStateKey, state, .OBJC_ASSOCIATION_RETAIN)
        return state
    }
    var lastPlanningSync: String? {
        get { objc_getAssociatedObject(self, &planningSyncKey) as? String }
        set { objc_setAssociatedObject(self, &planningSyncKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
}
