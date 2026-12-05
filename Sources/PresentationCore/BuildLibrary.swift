#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
import Foundation

public enum WorkspaceCatalog {
    public static let examples: [(slug: String, name: String)] = [
        ("sunday-services", "Sunday Services"),
        ("youth", "Youth"),
        ("vbs", "VBS"),
        ("life-recovery", "Life Recovery"),
    ]

    public static func name(for slug: String) -> String {
        examples.first { $0.slug == slug }?.name ?? slug.replacingOccurrences(of: "-", with: " ").capitalized
    }
}

public struct SlideBreakOverride: Codable, Equatable {
    public var arrangementID: String
    public var chartHash: String
    public var linesPerSlide: Int

    public init(arrangementID: String, chartHash: String, linesPerSlide: Int) {
        self.arrangementID = arrangementID
        self.chartHash = chartHash
        self.linesPerSlide = max(1, min(8, linesPerSlide))
    }
}

public enum SlideText {
    public static func runs(in xml: String) -> [String] {
        var lines: [String] = []
        var search = xml.startIndex
        while let open = xml.range(of: "<a:t", range: search..<xml.endIndex) {
            guard let start = xml.range(of: ">", range: open.lowerBound..<xml.endIndex),
                  let end = xml.range(of: "</a:t>", range: start.upperBound..<xml.endIndex) else { break }
            let text = decode(String(xml[start.upperBound..<end.lowerBound])).trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { lines.append(text) }
            search = end.upperBound
        }
        return lines
    }

    private static func decode(_ text: String) -> String {
        text.replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }
}

public enum SlideBreaks {
    public static func hash(chart: String) -> String {
        let digest = SHA256.hash(data: Data(chart.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func load(arrangementID: String, chart: String, library: LibraryLayout) -> SlideBreakOverride? {
        guard let safe = SafePath.storageID(arrangementID) else { return nil }
        let url = library.overridesDirectory.appendingPathComponent("\(safe).json")
        guard let data = try? Data(contentsOf: url),
              let saved = try? JSONDecoder().decode(SlideBreakOverride.self, from: data),
              saved.chartHash == hash(chart: chart) else { return nil }
        return saved
    }

    public static func save(_ override: SlideBreakOverride, library: LibraryLayout) throws {
        try library.prepare()
        guard let safe = SafePath.storageID(override.arrangementID) else { throw StorageError.unsafeName }
        try AtomicFile.write(override, to: library.overridesDirectory.appendingPathComponent("\(safe).json"))
    }
}

public struct EditableSong: Equatable {
    public var id: String
    public var title: String
    public var arrangementID: String
    public var chartText: String
    public var linesPerSlide: Int
    public init(id: String, title: String, arrangementID: String, chartText: String, linesPerSlide: Int) {
        self.id = id
        self.title = title
        self.arrangementID = arrangementID
        self.chartText = chartText
        self.linesPerSlide = linesPerSlide
    }
}

public struct EditableItem: Identifiable, Equatable {
    public var id: String
    public var type: String
    public var title: String
    public var position: Int
    public var songID: String?
}

public enum PlanEditor {
    public static func songs(in library: LibraryLayout) -> [EditableSong] {
        let files = (try? FileManager.default.contentsOfDirectory(at: library.songsDirectory, includingPropertiesForKeys: nil)) ?? []
        return files.compactMap { url -> EditableSong? in
            guard let object = json(url), let id = object["id"] as? String else { return nil }
            let arrangement = (object["arrangements"] as? [[String: Any]])?.first
            let chart = arrangement?["chart_text"] as? String ?? ""
            let arrangementID = arrangement?["id"] as? String ?? id
            let saved = SlideBreaks.load(arrangementID: arrangementID, chart: chart, library: library)
            return EditableSong(id: id, title: object["title"] as? String ?? "Song", arrangementID: arrangementID, chartText: chart, linesPerSlide: saved?.linesPerSlide ?? 2)
        }.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    public static func items(in library: LibraryLayout) -> [EditableItem] {
        guard let plan = firstPlan(in: library) else { return [] }
        return ((plan["items"] as? [[String: Any]]) ?? []).enumerated().map { offset, item in
            EditableItem(
                id: item["id"] as? String ?? UUID().uuidString,
                type: item["type"] as? String ?? "other",
                title: item["title"] as? String ?? "Item",
                position: item["position"] as? Int ?? offset + 1,
                songID: item["song_id"] as? String
            )
        }.sorted { $0.position < $1.position }
    }

    public static func saveSong(_ song: EditableSong, library: LibraryLayout) throws {
        guard let safe = SafePath.storageID(song.id), SafePath.storageID(song.arrangementID) != nil else { throw StorageError.unsafeName }
        let url = library.songsDirectory.appendingPathComponent("\(safe).json")
        var object = json(url) ?? ["id": song.id, "arrangements": [["id": song.arrangementID, "chart_format": "pco_inline"]]]
        object["title"] = song.title
        var arrangements = object["arrangements"] as? [[String: Any]] ?? []
        if arrangements.isEmpty { arrangements = [["id": song.arrangementID]] }
        arrangements[0]["chart_text"] = song.chartText
        arrangements[0]["id"] = song.arrangementID
        arrangements[0]["slide_breaks"] = ChartParser.slideBreakMarks(in: song.chartText).map { ["section": $0.section, "after_line": $0.afterLine] }
        object["arrangements"] = arrangements
        try AtomicFile.write(try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]), to: url)
        try SlideBreaks.save(SlideBreakOverride(arrangementID: song.arrangementID, chartHash: SlideBreaks.hash(chart: song.chartText), linesPerSlide: song.linesPerSlide), library: library)
    }

    public static func addItem(title: String, type: String, library: LibraryLayout) throws {
        var plan = try requirePlan(library)
        var items = plan["items"] as? [[String: Any]] ?? []
        let position = (items.compactMap { $0["position"] as? Int }.max() ?? 0) + 1
        items.append(["id": UUID().uuidString, "type": type, "title": title, "position": position, "updated_at": ISO8601DateFormatter().string(from: Date())])
        plan["items"] = items
        try write(plan, library: library)
    }

    public static func deleteItem(id: String, library: LibraryLayout) throws {
        var plan = try requirePlan(library)
        var items = plan["items"] as? [[String: Any]] ?? []
        items.removeAll { $0["id"] as? String == id }
        for index in items.indices { items[index]["position"] = index + 1 }
        plan["items"] = items
        try write(plan, library: library)
    }

    public static func moveItem(id: String, direction: Int, library: LibraryLayout) throws {
        var plan = try requirePlan(library)
        var items = ((plan["items"] as? [[String: Any]]) ?? []).sorted { ($0["position"] as? Int ?? 0) < ($1["position"] as? Int ?? 0) }
        guard let index = items.firstIndex(where: { $0["id"] as? String == id }) else { return }
        let target = index + direction
        guard items.indices.contains(target) else { return }
        items.swapAt(index, target)
        for cursor in items.indices { items[cursor]["position"] = cursor + 1 }
        plan["items"] = items
        try write(plan, library: library)
    }

    public static func linesPerSlide(for chart: String, arrangementID: String, library: LibraryLayout, fallback: Int) -> Int {
        SlideBreaks.load(arrangementID: arrangementID, chart: chart, library: library)?.linesPerSlide ?? fallback
    }

    private static func requirePlan(_ library: LibraryLayout) throws -> [String: Any] {
        if let plan = firstPlan(in: library) { return plan }
        let created: [String: Any] = [
            "id": UUID().uuidString,
            "title": "Service",
            "items": [],
        ]
        try write(created, library: library)
        return created
    }

    private static func firstPlan(in library: LibraryLayout) -> [String: Any]? {
        PlanningBundle.newestJSON(in: library.plansDirectory).flatMap(json)
    }

    private static func write(_ plan: [String: Any], library: LibraryLayout) throws {
        guard let id = SafePath.storageID(plan["id"] as? String ?? "") ?? SafePath.storageID(UUID().uuidString) else {
            throw StorageError.unsafeName
        }
        try library.prepare()
        try AtomicFile.write(try JSONSerialization.data(withJSONObject: plan, options: [.prettyPrinted, .sortedKeys]), to: library.plansDirectory.appendingPathComponent("\(id).json"))
    }

    private static func json(_ url: URL) -> [String: Any]? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }
}

public struct PendingLibraryChange: Identifiable, Equatable {
    public var id: String
    public var path: String
    public var summary: String
    public init(id: String, path: String, summary: String) {
        self.id = id
        self.path = path
        self.summary = summary
    }
}

public enum LiveChangeGate {
    /// A file that belongs to the item currently on Program waits for the operator.
    public static func affectsLiveItem(fileURL: URL, liveItemID: String?, liveSongID: String?) -> Bool {
        let stem = fileURL.deletingPathExtension().lastPathComponent
        if let liveSongID, stem == liveSongID { return true }
        if let liveItemID, stem == liveItemID { return true }
        if fileURL.lastPathComponent.hasPrefix("plan") || fileURL.deletingLastPathComponent().lastPathComponent == "plans" {
            guard let object = try? JSONSerialization.jsonObject(with: Data(contentsOf: fileURL)) as? [String: Any] else { return false }
            let items = object["items"] as? [[String: Any]] ?? []
            return items.contains { $0["id"] as? String == liveItemID }
        }
        return false
    }
}
