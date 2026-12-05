import Foundation

/// On-disk layout for a later cloud-folder sync and for workspaces.
/// One file per song, plan, bible, and the live state. Writes are atomic.
/// Shared bibles live beside workspaces so every ministry can use them.
public struct LibraryLayout {
    public let root: URL
    public let workspaceSlug: String
    public var workspaceDirectoryOverride: URL?

    public init(root: URL, workspaceSlug: String = "sunday-services", workspaceDirectoryOverride: URL? = nil) {
        self.root = root
        self.workspaceSlug = workspaceSlug
        self.workspaceDirectoryOverride = workspaceDirectoryOverride
    }

    public var workspacesDirectory: URL { root.appendingPathComponent("workspaces") }
    public var safeSlug: String { SafePath.storageID(workspaceSlug) ?? "sunday-services" }
    public var workspaceDirectory: URL { workspaceDirectoryOverride ?? workspacesDirectory.appendingPathComponent(safeSlug) }
    public var songsDirectory: URL { workspaceDirectory.appendingPathComponent("songs") }
    public var plansDirectory: URL { workspaceDirectory.appendingPathComponent("plans") }
    public var mediaDirectory: URL { workspaceDirectory.appendingPathComponent("media") }
    public var overridesDirectory: URL { workspaceDirectory.appendingPathComponent("overrides") }
    public var stylesFile: URL { workspaceDirectory.appendingPathComponent("styles.json") }
    public var presetsFile: URL { workspaceDirectory.appendingPathComponent("presets.json") }
    public var liveStateFile: URL { workspaceDirectory.appendingPathComponent("live-state.json") }
    public var sundayLockFile: URL { workspaceDirectory.appendingPathComponent("sunday-lock.json") }
    public var workspaceFile: URL { workspaceDirectory.appendingPathComponent("workspace.json") }
    public var biblesDirectory: URL { root.appendingPathComponent("bibles") }

    public func prepare() throws {
        let manager = FileManager.default
        for url in [songsDirectory, plansDirectory, mediaDirectory, overridesDirectory, biblesDirectory] {
            try manager.createDirectory(at: url, withIntermediateDirectories: true)
        }
        if !manager.fileExists(atPath: workspaceFile.path) {
            let record = WorkspaceRecord(
                slug: safeSlug,
                name: safeSlug.replacingOccurrences(of: "-", with: " ").capitalized,
                cloudFolder: nil
            )
            try AtomicFile.write(record, to: workspaceFile)
        }
    }
}

public struct WorkspaceRecord: Codable, Equatable {
    public var slug: String
    public var name: String
    /// Reserved for bring-your-own-cloud sync. Nil means this folder is local only.
    public var cloudFolder: String?
    public var updatedAt: String

    public init(slug: String, name: String, cloudFolder: String?, updatedAt: String = ISO8601DateFormatter().string(from: Date())) {
        self.slug = slug
        self.name = name
        self.cloudFolder = cloudFolder
        self.updatedAt = updatedAt
    }
}

public enum SafePath {
    /// File names that come from a plan, a song, or a workspace. Slashes and `..` are rejected.
    public static func storageID(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...128).contains(trimmed.count), trimmed != ".", trimmed != ".." else { return nil }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-")
        guard trimmed.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        return trimmed
    }

    public static func allowedRoot(_ url: URL) -> Bool {
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.resolvingSymlinksInPath().path
        let temporary = URL(fileURLWithPath: NSTemporaryDirectory()).standardizedFileURL.resolvingSymlinksInPath().path
        let roots = [home, temporary, "/tmp", "/private/tmp", "/Volumes"]
        return roots.contains { root in path == root || path.hasPrefix(root + "/") }
    }

    /// A file the local API may read. The operator's open panel is not limited by this.
    public static func importFile(_ path: String) -> URL? {
        let url = URL(fileURLWithPath: path).standardizedFileURL
        let ext = url.pathExtension.lowercased()
        guard ["json", "xml", "pdf", "pptx", "key", "kth"].contains(ext) else { return nil }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else { return nil }
        let package = ext == "key" || ext == "kth"
        guard package || !isDirectory.boolValue else { return nil }
        let resolved = url.resolvingSymlinksInPath()
        guard allowedRoot(resolved) else { return nil }
        return resolved
    }

    public static func exportPDF(_ path: String) -> URL? {
        let url = URL(fileURLWithPath: path).standardizedFileURL
        guard url.pathExtension.lowercased() == "pdf" else { return nil }
        let parent = url.deletingLastPathComponent()
        guard allowedRoot(parent) else { return nil }
        if FileManager.default.fileExists(atPath: url.path) {
            guard allowedRoot(url.resolvingSymlinksInPath()) else { return nil }
        }
        return url
    }

    /// A folder the app may watch and write songs into. The home folder itself is not a workspace.
    public static func cloudFolder(_ path: String) -> URL? {
        guard !path.isEmpty else { return nil }
        let url = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
        guard allowedRoot(url) else { return nil }
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.resolvingSymlinksInPath().path
        if url.path == home || url.path == "/tmp" || url.path == "/private/tmp" || url.path == "/Volumes" { return nil }
        return url
    }
}

public enum StorageError: LocalizedError {
    case unsafeName
    public var errorDescription: String? {
        switch self {
        case .unsafeName: return "That name cannot be used as a file. Use letters, numbers, dots, or dashes."
        }
    }
}

public enum AtomicFile {
    public static func write(_ data: Data, to url: URL) throws {
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let temp = folder.appendingPathComponent(".\(url.lastPathComponent).\(UUID().uuidString).tmp")
        try data.write(to: temp, options: .atomic)
        #if os(Linux)
        // replaceItemAt on swift-corelibs can delete the destination and then fail.
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
        try FileManager.default.moveItem(at: temp, to: url)
        #else
        if FileManager.default.fileExists(atPath: url.path) {
            _ = try FileManager.default.replaceItemAt(url, withItemAt: temp)
        } else {
            try FileManager.default.moveItem(at: temp, to: url)
        }
        #endif
    }

    public static func write<T: Encodable>(_ value: T, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try write(try encoder.encode(value), to: url)
    }
}

public struct PersistedLiveState: Codable, Equatable {
    public var planID: String
    public var planTitle: String
    public var liveIndex: Int
    public var previewIndex: Int
    public var itemIndex: Int
    public var cleared: [String]
    public var announcement: String
    public var overlay: String
    public var message: String
    public var maskEnabled: Bool
    public var activePreset: String
    public var cleanShutdown: Bool
    public var savedAt: String

    public init(planID: String, planTitle: String, liveIndex: Int, previewIndex: Int, itemIndex: Int, cleared: [String], announcement: String, overlay: String, message: String, maskEnabled: Bool, activePreset: String, cleanShutdown: Bool) {
        self.planID = planID
        self.planTitle = planTitle
        self.liveIndex = liveIndex
        self.previewIndex = previewIndex
        self.itemIndex = itemIndex
        self.cleared = cleared
        self.announcement = announcement
        self.overlay = overlay
        self.message = message
        self.maskEnabled = maskEnabled
        self.activePreset = activePreset
        self.cleanShutdown = cleanShutdown
        self.savedAt = ISO8601DateFormatter().string(from: Date())
    }
}
