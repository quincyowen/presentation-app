#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
import Foundation

public struct CatalogSong: Codable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var author: String
    public var lyrics: String
    /// Rules file text (`lines_per_slide = 2`) applied to this song. Nil uses the catalog default.
    public var lyricRules: String?
    /// Motion background for this song. Nil inherits the service default.
    public var motion: MotionChoice?
    /// CCLI song number. Stored on the song only. Nothing is reported.
    public var ccli: String?

    public init(id: String, title: String, author: String, lyrics: String, lyricRules: String? = nil, motion: MotionChoice? = nil, ccli: String? = nil) {
        self.id = id
        self.title = title
        self.author = author
        self.lyrics = lyrics
        self.lyricRules = lyricRules
        self.motion = motion
        self.ccli = ccli
    }
}

public struct GradientBackground: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var top: RGBAColor
    public var bottom: RGBAColor

    public init(id: String, name: String, top: RGBAColor, bottom: RGBAColor) {
        self.id = id
        self.name = name
        self.top = top
        self.bottom = bottom
    }
}

public struct ServiceOrderItem: Codable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var kind: String
    public var songID: String?
    public var lines: [String]
    /// Image or muted video used behind this item.
    public var mediaPath: String?
    /// Motion background for this item. Nil inherits the song, then the service default.
    public var motion: MotionChoice?

    public init(id: String, title: String, kind: String, songID: String?, lines: [String], mediaPath: String? = nil, motion: MotionChoice? = nil) {
        self.id = id
        self.title = title
        self.kind = kind
        self.songID = songID
        self.lines = lines
        self.mediaPath = mediaPath
        self.motion = motion
    }
}

public struct MediaAsset: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var path: String
    /// image or video. Video backgrounds stay muted.
    public var kind: String

    public init(id: String, name: String, path: String, kind: String) {
        self.id = id
        self.name = name
        self.path = path
        self.kind = kind
    }

    public var isVideo: Bool { kind == "video" }
}

public struct LiveBackgroundChoice: Codable, Equatable {
    public enum Kind: String, Codable, Equatable {
        case color
        case media
    }

    public var kind: Kind
    /// Color id or media item id.
    public var id: String
    /// Media file for `.media`.
    public var mediaPath: String?

    public init(kind: Kind, id: String, mediaPath: String? = nil) {
        self.kind = kind
        self.id = id
        self.mediaPath = mediaPath
    }
}

public struct SongCatalog: Codable, Equatable {
    public var organizationName: String
    public var serviceTitle: String
    public var songs: [CatalogSong]
    public var backgrounds: [GradientBackground]
    public var order: [ServiceOrderItem]
    public var activeBackgroundID: String
    public var seeded: Bool
    public var logoPath: String?
    public var media: [MediaAsset]?
    /// Slide id to a background file, when one slide should differ from its item.
    public var slideMedia: [String: String]?
    /// Motion background used when a song or item does not set its own.
    public var motionDefault: MotionChoice?
    /// The background the operator picked in the Media Bin. It applies to the whole service,
    /// above any per-song or per-item motion look, until another one is picked.
    public var liveBackground: LiveBackgroundChoice?
    /// Macros the operator made. Built-in ones come from CueLibrary.
    public var macros: [Macro]?
    /// Slide id to the macros that slide fires. Set once a slide is edited; it overrides its template.
    public var slideMacros: [String: [String]]?
    /// Item type (template) to the macros its slides fire by default, e.g. "scripture".
    public var templateMacros: [String: [String]]?

    public init(organizationName: String, serviceTitle: String, songs: [CatalogSong], backgrounds: [GradientBackground], order: [ServiceOrderItem], activeBackgroundID: String, seeded: Bool, logoPath: String? = nil, media: [MediaAsset]? = nil, slideMedia: [String: String]? = nil, motionDefault: MotionChoice? = nil, liveBackground: LiveBackgroundChoice? = nil) {
        self.organizationName = organizationName
        self.serviceTitle = serviceTitle
        self.songs = songs
        self.backgrounds = backgrounds
        self.order = order
        self.activeBackgroundID = activeBackgroundID
        self.seeded = seeded
        self.logoPath = logoPath
        self.media = media
        self.slideMedia = slideMedia
        self.motionDefault = motionDefault
        self.liveBackground = liveBackground
    }

    public static func empty() -> SongCatalog {
        SongCatalog(
            organizationName: "Sample Congregation",
            serviceTitle: "Sunday Morning",
            songs: [],
            backgrounds: [],
            order: [],
            activeBackgroundID: "",
            seeded: true
        )
    }

    public var activeBackground: GradientBackground? {
        backgrounds.first { $0.id == activeBackgroundID } ?? backgrounds.first
    }

    public func search(_ query: String) -> [CatalogSong] {
        let sorted = songs.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return sorted }
        let folded = needle.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return sorted.filter { song in
            [song.title, song.author, song.lyrics].contains { field in
                field.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current).contains(folded)
            }
        }
    }

    public mutating func upsert(_ song: CatalogSong) {
        if let index = songs.firstIndex(where: { $0.id == song.id }) {
            songs[index] = song
            for index in order.indices where order[index].songID == song.id {
                order[index].title = song.title
            }
        } else {
            songs.append(song)
        }
    }

    public mutating func deleteSong(id: String) {
        songs.removeAll { $0.id == id }
        order.removeAll { $0.songID == id }
    }

    public mutating func addSongToOrder(songID: String) {
        guard let song = songs.first(where: { $0.id == songID }) else { return }
        order.append(ServiceOrderItem(id: UUID().uuidString, title: song.title, kind: "song", songID: song.id, lines: []))
    }

    public mutating func removeOrderItem(id: String) {
        order.removeAll { $0.id == id }
    }
}

public enum SongCatalogStore {
    public static var applicationSupportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("PresentationApp", isDirectory: true)
    }

    public static var applicationSupportURL: URL {
        applicationSupportDirectory.appendingPathComponent("catalog.json")
    }

    public static func load(from url: URL) throws -> SongCatalog {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(SongCatalog.self, from: data)
    }

    public static func save(_ catalog: SongCatalog, to url: URL = applicationSupportURL) throws {
        try AtomicFile.write(catalog, to: url)
    }

    /// First launch writes the public-domain demo. A library that is already on disk is left alone.
    public static func loadOrSeed(at url: URL = applicationSupportURL) throws -> SongCatalog {
        if FileManager.default.fileExists(atPath: url.path) {
            return try load(from: url)
        }
        let catalog = DemoContent.catalog()
        try save(catalog, to: url)
        return catalog
    }
}

public enum StableID {
    public static func uuid(_ key: String) -> UUID {
        let digest = Array(SHA256.hash(data: Data(key.utf8)))
        let bytes = Array(digest.prefix(16))
        let b6 = (bytes[6] & 0x0F) | 0x40
        let b8 = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], b6, bytes[7],
            b8, bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}

public enum CatalogPlan {
    public static let id = "sunday-morning"

    public static func make(from catalog: SongCatalog, rules: LyricRules = LyricRules()) -> ServicePlan {
        var slides: [PlanSlide] = []
        for (itemIndex, item) in catalog.order.enumerated() {
            let itemID = StableID.uuid("item|\(item.id)")
            if item.kind == "song", let songID = item.songID, let song = catalog.songs.first(where: { $0.id == songID }) {
                let imported = song.slides(defaultRules: rules)
                if imported.isEmpty {
                    slides.append(slide(
                        item: item, itemID: itemID, itemIndex: itemIndex, type: .song,
                        section: "Song", lines: ["No lyrics yet."], ordinal: 0, songID: song.id
                    ))
                }
                for (ordinal, group) in imported.enumerated() {
                    slides.append(slide(
                        item: item, itemID: itemID, itemIndex: itemIndex, type: .song,
                        section: group.section, lines: group.lines, ordinal: ordinal, songID: song.id,
                        title: song.title
                    ))
                }
            } else {
                let type: ItemType = item.kind == "announcement" ? .announcement : .header
                let lines = item.lines.isEmpty ? [item.title] : item.lines
                slides.append(slide(
                    item: item, itemID: itemID, itemIndex: itemIndex, type: type,
                    section: SectionLabel.display(item.kind), lines: lines, ordinal: 0, songID: nil
                ))
            }
        }
        return ServicePlan(id: id, organizationName: catalog.organizationName, title: catalog.serviceTitle, slides: slides)
    }

    private static func slide(item: ServiceOrderItem, itemID: UUID, itemIndex: Int, type: ItemType, section: String, lines: [String], ordinal: Int, songID: String?, title: String? = nil) -> PlanSlide {
        PlanSlide(
            id: StableID.uuid("\(item.id)|\(section)|\(ordinal)|\(lines.joined(separator: "\n"))"),
            itemID: itemID,
            itemTitle: title ?? item.title,
            itemType: type,
            sectionLabel: section,
            lines: lines,
            reference: nil,
            itemIndex: itemIndex,
            songID: songID
        )
    }
}
