import Foundation

public struct MediaLibraryStore {
    public var root: URL

    public init(root: URL) {
        self.root = root
    }

    public static var applicationSupportRoot: URL {
        SongCatalogStore.applicationSupportDirectory
    }

    public var fileURL: URL { root.appendingPathComponent("media-library.json") }
    public var mediaDirectory: URL { root.appendingPathComponent("Media", isDirectory: true) }
    public var logoDirectory: URL { root.appendingPathComponent("Logos", isDirectory: true) }
    public var thumbnailDirectory: URL { root.appendingPathComponent("Thumbnails", isDirectory: true) }

    public func prepare() throws {
        for url in [root, mediaDirectory, logoDirectory, thumbnailDirectory] {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    public func load() throws -> MediaLibrary {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return MediaLibrary() }
        let data = try Data(contentsOf: fileURL)
        var library = try JSONDecoder().decode(MediaLibrary.self, from: data)
        library.forceMuted()
        return library
    }

    public func loadOrEmpty() -> MediaLibrary {
        (try? load()) ?? MediaLibrary()
    }

    public func save(_ library: MediaLibrary) throws {
        var copy = library
        copy.forceMuted()
        try AtomicFile.write(copy, to: fileURL)
    }

    public func fileURL(relativePath: String) -> URL {
        root.appendingPathComponent(relativePath)
    }

    public static func isAllowedImport(_ url: URL) -> Bool {
        let resolved = url.standardizedFileURL.resolvingSymlinksInPath()
        return SafePath.allowedRoot(resolved)
    }
}

public enum MediaLibraryError: LocalizedError, Equatable {
    case message(String)

    public var errorDescription: String? {
        switch self {
        case .message(let value): return value
        }
    }
}
