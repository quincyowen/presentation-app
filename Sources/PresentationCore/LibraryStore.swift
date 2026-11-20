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
    public var workspaceDirectory: URL { workspaceDirectoryOverride ?? workspacesDirectory.appendingPathComponent(workspaceSlug) }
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
                slug: workspaceSlug,
                name: workspaceSlug.replacingOccurrences(of: "-", with: " ").capitalized,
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

public enum AtomicFile {
    public static func write(_ data: Data, to url: URL) throws {
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let temp = folder.appendingPathComponent(".\(url.lastPathComponent).\(UUID().uuidString).tmp")
        try data.write(to: temp, options: .atomic)
        if FileManager.default.fileExists(atPath: url.path) {
            _ = try FileManager.default.replaceItemAt(url, withItemAt: temp)
        } else {
            try FileManager.default.moveItem(at: temp, to: url)
        }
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
