import Foundation
import PresentationCore

extension Engine {
    func liveBackgroundPath() -> String? {
        guard let slide = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex] : nil else { return nil }
        if cleared.contains(.background) { return nil }
        if let override = catalog.slideMedia?[slide.id.uuidString], FileManager.default.fileExists(atPath: override) {
            return override
        }
        guard catalog.order.indices.contains(slide.itemIndex) else { return nil }
        let path = catalog.order[slide.itemIndex].mediaPath
        if let path, FileManager.default.fileExists(atPath: path) { return path }
        return nil
    }

    func apiApplyLyricRules(_ body: [String: Any]) throws -> [String: Any] {
        try onMain {
            let songKey = ((body["song"] as? String) ?? (body["item"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !songKey.isEmpty else { throw PluginError.unavailable("Name a song or item.") }
            let rulesText = body["rules"] as? String ?? ""
            let rules = LyricRulesParser.parse(rulesText.isEmpty ? nil : rulesText)
            var next = catalog
            guard let index = next.songs.firstIndex(where: { $0.id == songKey || $0.title.caseInsensitiveCompare(songKey) == .orderedSame }) else {
                throw PluginError.unavailable("No song named \(songKey).")
            }
            next.songs[index].lyricRules = rulesText.isEmpty ? LyricRulesWriter.render(rules) : rulesText
            catalog = next
            try? SongCatalogStore.save(catalog)
            let count = LyricImporter.slides(from: next.songs[index].lyrics, rules: rules).count
            rebuildPlanFromCatalog()
            statusLine = "\(next.songs[index].title) is \(count) slides."
            return ["song": next.songs[index].id, "title": next.songs[index].title, "slides": count, "linesPerSlide": rules.linesPerSlide]
        }
    }

    func apiImportPlanningCenter(_ body: [String: Any]) throws -> [String: Any] {
        try onMain {
            let loaded = try PlanningCenterImport.load(body: body, linesPerSlide: linesPerSlide, library: library)
            catalogOwnsService = false
            plan = loaded.plan
            liveIndex = 0
            previewIndex = min(1, max(0, plan.slides.count - 1))
            publishSnapshot()
            broadcast()
            statusLine = "Loaded \(loaded.plan.title) from an offline Planning Center file."
            return ["title": loaded.plan.title, "slides": loaded.plan.slides.count, "offline": true, "organization": loaded.organizationName]
        }
    }

    func apiRouteOutput(_ id: UUID, _ body: [String: Any]) throws -> [String: Any] {
        try onMain {
            guard outputs.contains(where: { $0.id == id }) else {
                throw PluginError.unavailable("No output \(id.uuidString).")
            }
            let json = JSONValue(any: body)
            guard let object = json.object, let config = AirPlayConfigCleaner.clean(object) else {
                throw PluginError.unavailable("Name an AirPlay receiver.")
            }
            let assigned = AirPlayRouting.assign(
                outputIDs: [id.uuidString],
                receivers: [AirPlayReceiver(id: config.receiverID, name: config.name)],
                existing: [:]
            )
            guard assigned[id.uuidString] == config.receiverID else {
                throw PluginError.unavailable("That receiver could not be assigned.")
            }
            if let index = outputs.firstIndex(where: { $0.id == id }) {
                outputs[index].kind = .airPlay
                outputs[index].name = config.name
            }
            let size = AirPlayResolution.size(for: config.resolution)
            statusLine = "\(config.name) is routed to \(config.receiverID). The picture stays in a window."
            publishSnapshot()
            return [
                "id": id.uuidString,
                "receiver": config.receiverID,
                "name": config.name,
                "resolution": config.resolution,
                "frameRate": config.frameRate,
                "width": size.width,
                "height": size.height,
            ]
        }
    }

    func apiSetOutputLayers(_ id: UUID, _ names: [String]) throws -> [String: Any] {
        try onMain {
            guard let index = outputs.firstIndex(where: { $0.id == id }) else {
                throw PluginError.unavailable("No output \(id.uuidString).")
            }
            guard !names.isEmpty else { throw PluginError.unavailable("Name at least one layer.") }
            var chosen: [LayerKind] = []
            for name in names {
                guard let kind = LayerKind(apiName: name), kind.isVisual else {
                    throw PluginError.unavailable("Unknown layer \(name).")
                }
                if !chosen.contains(kind) { chosen.append(kind) }
            }
            outputs[index].layers = LayerKind.stackOrder.filter { chosen.contains($0) }
            outputs[index].presetName = "Custom"
            saveConfig()
            publishSnapshot()
            return ["id": id.uuidString, "layers": outputs[index].layers.map(\.rawValue)]
        }
    }

    func apiMotion() -> [String: Any] {
        onMain {
            let itemIndex = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemIndex : nil
            let current = MotionResolver.current(catalog: catalog, itemIndex: itemIndex)
            return [
                "looks": MotionLibrary.listJSON(),
                "current": motionJSON(current),
                "service": motionJSON(catalog.motionDefault),
            ]
        }
    }

    func apiSetMotion(_ body: [String: Any]) throws -> [String: Any] {
        try onMain {
            let scope = (body["scope"] as? String) ?? "service"
            let id = body["id"] as? String
            let clearing = (body["clear"] as? Bool) == true || ((body["look"] as? String) ?? "").lowercased() == "none"
            let choice = clearing ? nil : MotionTool.choice(from: body)
            var next = catalog
            guard MotionResolver.apply(choice: choice, scope: scope, id: id, catalog: &next) else {
                throw PluginError.unavailable("That song or item is not in the service.")
            }
            catalog = next
            try? SongCatalogStore.save(catalog)
            publishSnapshot()
            let shown = MotionResolver.current(catalog: catalog, itemIndex: plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemIndex : nil)
            statusLine = "Background is \(MotionLibrary.info(shown.look).name)."
            return ["current": motionJSON(shown)]
        }
    }

    private func motionJSON(_ choice: MotionChoice?) -> [String: Any] {
        guard let choice else { return ["look": "none"] }
        let clamped = choice.clamped()
        var object: [String: Any] = [
            "look": clamped.look,
            "name": MotionLibrary.info(clamped.look).name,
            "speed": clamped.speed,
            "primary": ["r": clamped.primary.r, "g": clamped.primary.g, "b": clamped.primary.b, "a": clamped.primary.a],
            "secondary": ["r": clamped.secondary.r, "g": clamped.secondary.g, "b": clamped.secondary.b, "a": clamped.secondary.a],
        ]
        if let path = clamped.videoPath { object["videoPath"] = path }
        return object
    }

    func importMedia(urls: [URL]) {
        if sundayLock {
            statusLine = "Sunday lock is on. Media imports wait until the lock is off."
            return
        }
        var next = catalog
        var assets = next.media ?? []
        for url in urls {
            let ext = url.pathExtension.lowercased()
            guard ["png", "jpg", "jpeg", "heic", "mp4", "mov", "m4v"].contains(ext) else { continue }
            let id = UUID().uuidString
            let dest = library.mediaDirectory.appendingPathComponent("\(id).\(ext)")
            do {
                try library.prepare()
                if FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.removeItem(at: dest)
                }
                try FileManager.default.copyItem(at: url, to: dest)
                assets.append(MediaAsset(id: id, name: url.deletingPathExtension().lastPathComponent, path: dest.path, kind: MediaBin.kind(for: dest.path)))
            } catch {
                statusLine = error.localizedDescription
            }
        }
        next.media = assets
        catalog = next
        try? SongCatalogStore.save(catalog)
        statusLine = "Media bin has \(assets.count) files. Video stays muted."
    }

    func importLogo(url: URL) {
        let ext = url.pathExtension.lowercased()
        guard ["png", "jpg", "jpeg", "heic"].contains(ext) else {
            statusLine = "Choose a PNG or JPEG for the logo."
            return
        }
        let dest = library.mediaDirectory.appendingPathComponent("logo.\(ext)")
        do {
            try library.prepare()
            if FileManager.default.fileExists(atPath: dest.path) { try FileManager.default.removeItem(at: dest) }
            try FileManager.default.copyItem(at: url, to: dest)
            var next = catalog
            next.logoPath = dest.path
            catalog = next
            try SongCatalogStore.save(catalog)
            statusLine = "Logo saved."
        } catch {
            statusLine = error.localizedDescription
        }
    }

    func assignMedia(path: String, toItem index: Int) {
        guard catalog.order.indices.contains(index) else { return }
        var next = catalog
        next.order[index].mediaPath = path
        catalog = next
        try? SongCatalogStore.save(catalog)
        publishSnapshot()
        statusLine = MediaBin.kind(for: path) == "video" ? "Video background is muted." : "Background set."
    }

    func assignMedia(path: String, toSlide index: Int) {
        guard plan.slides.indices.contains(index) else { return }
        var next = catalog
        var map = next.slideMedia ?? [:]
        map[plan.slides[index].id.uuidString] = path
        next.slideMedia = map
        catalog = next
        try? SongCatalogStore.save(catalog)
        publishSnapshot()
        statusLine = MediaBin.kind(for: path) == "video" ? "Video background is muted." : "Background set on this slide."
    }

    func apiSetLogo(enabled: Bool?) {
        onMain {
            let turnOn = enabled ?? !self.showingLogo
            if turnOn {
                self.clearToLogo()
            } else {
                self.showingLogo = false
                self.overlay = ""
                self.cleared.insert(.overlay)
                self.publishSnapshot()
                self.broadcast()
            }
        }
    }

    func apiMedia() -> [[String: Any]] {
        onMain {
            (self.catalog.media ?? []).map { ["id": $0.id, "name": $0.name, "kind": $0.kind] }
        }
    }

    func apiSetBackground(id: String, scope: String) throws -> [String: Any] {
        try onMain {
            guard let asset = (self.catalog.media ?? []).first(where: { $0.id == id }) else {
                throw PluginError.unavailable("No media \(id).")
            }
            guard self.plan.slides.indices.contains(self.liveIndex) else {
                throw PluginError.unavailable("Nothing is live.")
            }
            if scope == "slide" {
                self.assignMedia(path: asset.path, toSlide: self.liveIndex)
            } else {
                let item = self.plan.slides[self.liveIndex].itemIndex
                guard self.catalog.order.indices.contains(item) else {
                    throw PluginError.unavailable("The live item is not in the service order.")
                }
                self.assignMedia(path: asset.path, toItem: item)
            }
            self.cleared.remove(.background)
            self.publishSnapshot()
            self.broadcast()
            return self.apiLive()
        }
    }
}
