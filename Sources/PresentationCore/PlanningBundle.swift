import Foundation

/// Reads a Planning App bundle (schema 0.2) without requiring every field.
/// Unknown fields are ignored. Songs and plans are stored as one file each.
public enum PlanningBundle {
    public struct Loaded: Equatable {
        public var organizationName: String
        public var plan: ServicePlan
        public var songCount: Int
    }

    public static func load(data: Data, linesPerSlide: Int, library: LibraryLayout?) throws -> Loaded {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PlanningError.notAnObject
        }
        let organization = (root["organization"] as? [String: Any])?["name"] as? String ?? "Congregation"
        let songs = root["songs"] as? [[String: Any]] ?? []
        let plans = (root["plans"] as? [[String: Any]] ?? []).filter { ($0["deleted_at"] as? String) == nil }
        guard let planObject = plans.first else { throw PlanningError.noPlan }
        let songIndex = Dictionary(uniqueKeysWithValues: songs.compactMap { song -> (String, [String: Any])? in
            guard let id = song["id"] as? String else { return nil }
            return (id, song)
        })
        if let library {
            try library.prepare()
            for song in songs {
                guard let id = song["id"] as? String, let safe = SafePath.storageID(id) else { continue }
                let url = library.songsDirectory.appendingPathComponent("\(safe).json")
                if song["deleted_at"] as? String != nil {
                    try? FileManager.default.removeItem(at: url)
                    continue
                }
                try AtomicFile.write(jsonData(song), to: url)
            }
            if let id = planObject["id"] as? String, let safe = SafePath.storageID(id) {
                try AtomicFile.write(jsonData(planObject), to: library.plansDirectory.appendingPathComponent("\(safe).json"))
            }
        }
        let slides = slides(for: planObject, songs: songIndex, linesPerSlide: linesPerSlide, library: library)
        let plan = ServicePlan(
            id: planObject["id"] as? String ?? "",
            organizationName: organization,
            title: planObject["title"] as? String ?? "Service",
            slides: slides
        )
        return Loaded(organizationName: organization, plan: plan, songCount: songs.count)
    }

    public static func loadCached(library: LibraryLayout, linesPerSlide: Int) throws -> Loaded? {
        guard let planURL = newestJSON(in: library.plansDirectory) else { return nil }
        let planObject = try JSONSerialization.jsonObject(with: Data(contentsOf: planURL)) as? [String: Any] ?? [:]
        var songs: [String: [String: Any]] = [:]
        let songFiles = (try? FileManager.default.contentsOfDirectory(at: library.songsDirectory, includingPropertiesForKeys: nil)) ?? []
        for url in songFiles where url.pathExtension == "json" {
            if let object = try? JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any], let id = object["id"] as? String {
                songs[id] = object
            }
        }
        let workspace = (try? JSONDecoder().decode(WorkspaceRecord.self, from: Data(contentsOf: library.workspaceFile)))
        let slides = slides(for: planObject, songs: songs, linesPerSlide: linesPerSlide, library: library)
        return Loaded(
            organizationName: workspace?.name ?? "Congregation",
            plan: ServicePlan(id: planObject["id"] as? String ?? "", organizationName: workspace?.name ?? "Congregation", title: planObject["title"] as? String ?? "Service", slides: slides),
            songCount: songs.count
        )
    }

    static func slides(for plan: [String: Any], songs: [String: [String: Any]], linesPerSlide: Int, library: LibraryLayout? = nil) -> [PlanSlide] {
        let items = ((plan["items"] as? [[String: Any]]) ?? []).filter { ($0["deleted_at"] as? String) == nil }
            .sorted { ($0["position"] as? Int ?? 0) < ($1["position"] as? Int ?? 0) }
        var slides: [PlanSlide] = []
        for (offset, item) in items.enumerated() {
            let type = ItemType(rawValue: item["type"] as? String ?? "other") ?? .other
            if item["presentation_hint"] as? String == "no_lyrics" { continue }
            let title = item["title"] as? String ?? "Item"
            let itemID = UUID(uuidString: item["id"] as? String ?? "") ?? UUID()
            if type == .header { continue }
            if type == .song, let songID = item["song_id"] as? String, let song = songs[songID] {
                slides.append(contentsOf: songSlides(song: song, item: item, itemID: itemID, itemIndex: offset, title: title, linesPerSlide: linesPerSlide, library: library))
            } else if type == .scripture || (type == .sermon && item["scripture_reference"] != nil) {
                let reference = item["scripture_reference"] as? String
                let text = item["scripture_text"] as? String ?? ""
                let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                let groups = lines.isEmpty ? [[reference ?? title]] : ChartParser.reflow(lines, perSlide: linesPerSlide)
                for group in groups {
                    slides.append(PlanSlide(id: UUID(), itemID: itemID, itemTitle: title, itemType: .scripture, sectionLabel: "Scripture", lines: group, reference: reference, itemIndex: offset))
                }
            } else if type == .announcement {
                slides.append(PlanSlide(id: UUID(), itemID: itemID, itemTitle: title, itemType: .announcement, sectionLabel: "Announcement", lines: [title], reference: nil, itemIndex: offset))
            }
        }
        return slides
    }

    private static func songSlides(song: [String: Any], item: [String: Any], itemID: UUID, itemIndex: Int, title: String, linesPerSlide: Int, library: LibraryLayout?) -> [PlanSlide] {
        let arrangements = song["arrangements"] as? [[String: Any]] ?? []
        let arrangementID = item["arrangement_id"] as? String
        let arrangement = arrangements.first { $0["id"] as? String == arrangementID } ?? arrangements.first
        let chart = arrangement?["chart_text"] as? String ?? ""
        let arrangementKey = arrangement?["id"] as? String ?? ""
        let perSlide = library.flatMap { SlideBreaks.load(arrangementID: arrangementKey, chart: chart, library: $0)?.linesPerSlide } ?? linesPerSlide
        let sections = arrangement?["sections"] as? [[String: Any]] ?? []
        let marks = (arrangement?["slide_breaks"] as? [[String: Any]] ?? []).compactMap { row -> (section: String, afterLine: Int)? in
            guard let section = row["section"] as? String, let after = row["after_line"] as? Int else { return nil }
            return (section, after)
        }
        let parsed = ChartParser.apply(marks: marks, to: ChartParser.sectionChunks(from: chart))
        let byID = sectionBodies(parsed: parsed, declared: sections)
        let override = item["sequence_override"] as? [[String: Any]]
        let sequence = (override?.isEmpty == false ? override : arrangement?["sequence"] as? [[String: Any]]) ?? []
        let ordered: [(String, [[String]])]
        if sequence.isEmpty {
            ordered = parsed.map { ($0.label, $0.chunks) }
        } else {
            ordered = sequence.compactMap { entry in
                guard let id = entry["section_id"] as? String, let body = byID[id] else { return nil }
                return body
            }
        }
        let source = ordered.isEmpty ? parsed.map { ($0.label, $0.chunks) } : ordered
        var slides: [PlanSlide] = []
        for section in source {
            for group in ChartParser.reflowChunks(section.1, perSlide: perSlide) {
                slides.append(PlanSlide(id: UUID(), itemID: itemID, itemTitle: title, itemType: .song, sectionLabel: section.0, lines: group, reference: nil, itemIndex: itemIndex, songID: song["id"] as? String))
            }
        }
        return slides
    }

    /// Match chart headers to declared sections. Arrangement chart text wins over section excerpts.
    static func sectionBodies(parsed: [(label: String, chunks: [[String]])], declared: [[String: Any]]) -> [String: (String, [[String]])] {
        var result: [String: (String, [[String]])] = [:]
        for section in declared {
            guard let id = section["id"] as? String else { continue }
            let label = section["label"] as? String ?? section["short"] as? String ?? "Section"
            let match = parsed.first { header, _ in
                header.compare(label, options: .caseInsensitive) == .orderedSame
                    || ChartParser.normalizeHeader(header).compare(ChartParser.normalizeHeader(label), options: .caseInsensitive) == .orderedSame
            }
            if let match {
                result[id] = (match.label, match.chunks)
            }
        }
        return result
    }

    static func newestJSON(in directory: URL) -> URL? {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey]
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys))) ?? []
        return files.filter { $0.pathExtension == "json" }.max { lhs, rhs in
            let left = (try? lhs.resourceValues(forKeys: keys).contentModificationDate) ?? .distantPast
            let right = (try? rhs.resourceValues(forKeys: keys).contentModificationDate) ?? .distantPast
            if left == right { return lhs.lastPathComponent > rhs.lastPathComponent }
            return left < right
        }
    }

    private static func jsonData(_ object: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    }
}

public enum PlanningError: LocalizedError {
    case notAnObject
    case noPlan
    public var errorDescription: String? {
        switch self {
        case .notAnObject: return "That file is not a Planning App bundle."
        case .noPlan: return "The bundle has no service plan."
        }
    }
}
