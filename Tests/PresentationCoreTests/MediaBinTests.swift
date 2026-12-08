import XCTest
@testable import PresentationCore

final class MediaBinTests: XCTestCase {
    private var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("mediabin-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: root) }

    private func binWithMedia() throws -> (MediaLibraryService, MediaItem, MediaItem) {
        let incoming = root.appendingPathComponent("incoming")
        try FileManager.default.createDirectory(at: incoming, withIntermediateDirectories: true)
        try Data("image".utf8).write(to: incoming.appendingPathComponent("welcome.jpg"))
        try Data("video".utf8).write(to: incoming.appendingPathComponent("loop.mp4"))
        let bin = MediaLibraryService(root: root.appendingPathComponent("library"), probe: StubMediaProbe())
        _ = try bin.importURLs([incoming.appendingPathComponent("welcome.jpg"), incoming.appendingPathComponent("loop.mp4")])
        let image = try XCTUnwrap(bin.library.items.first { $0.kind == .image })
        let video = try XCTUnwrap(bin.library.items.first { $0.kind == .video })
        return (bin, image, video)
    }

    func testBehaviorDefaultsToBackgroundAndOldBinsStillOpen() throws {
        XCTAssertEqual(MediaSettings.standard(for: .video).behavior, .background)
        let old = #"{"loop":true,"trimStart":0,"scale":"fill","background":"video","transport":"paused","position":0,"muted":true}"#
        let settings = try JSONDecoder().decode(MediaSettings.self, from: Data(old.utf8))
        XCTAssertEqual(settings.behavior, .background)
        XCTAssertTrue(settings.muted)
    }

    func testRightClickBehaviorIsSavedAndReported() throws {
        let (bin, image, video) = try binWithMedia()
        try bin.updateSettings(id: video.id, patch: MediaSettingsPatch(behavior: .foreground))
        try bin.updateSettings(id: image.id, patch: MediaSettingsPatch(scale: .fit, behavior: .foreground))
        let reopened = MediaLibraryService(root: root.appendingPathComponent("library"), probe: StubMediaProbe())
        XCTAssertEqual(reopened.item(id: video.id)?.settings.behavior, .foreground)
        XCTAssertEqual(reopened.item(id: image.id)?.settings.scale, .fit)
        XCTAssertTrue(reopened.item(id: video.id)?.settings.muted ?? false, "Behavior never unmutes")
        let response = try reopened.handle(method: "POST", segments: ["v1", "media", "settings"], query: [:], body: ["id": video.id, "behavior": "background"])
        XCTAssertEqual(reopened.item(id: video.id)?.settings.behavior, .background)
        _ = response
    }

    func testForegroundMediaCoversTheSlideTextOnlyWhileLive() throws {
        let (bin, _, video) = try binWithMedia()
        XCTAssertFalse(MediaBehavior.coversText(video, backgroundCleared: false))
        let front = try bin.updateSettings(id: video.id, patch: MediaSettingsPatch(behavior: .foreground))
        XCTAssertTrue(MediaBehavior.coversText(front, backgroundCleared: false))
        XCTAssertFalse(MediaBehavior.coversText(front, backgroundCleared: true), "clearing the media shows the words again")
        XCTAssertFalse(MediaBehavior.coversText(nil, backgroundCleared: false))
    }

    func testFoldersAndPlaylistsFilterTheMediaBinButKeepColors() throws {
        let (bin, image, video) = try binWithMedia()
        let playlist = try bin.addPlaylist(name: "Walk in")
        try bin.addToPlaylist(itemID: video.id, playlistID: playlist.id)
        let tiles = MediaBinPanel.tiles(
            state: BackgroundLayerState(cleared: false, colorName: "Black", colorID: "black"),
            colors: [GradientBackground(id: "black", name: "Black", top: .black, bottom: .black)],
            media: [image, video].map { BackgroundMediaChoice(id: $0.id, name: $0.name, path: $0.relativePath, isVideo: $0.kind == .video, behavior: $0.settings.behavior) }
        )
        let inPlaylist = Set(bin.library.search(text: "", kind: nil, folderID: nil, playlistID: playlist.id).map(\.id))
        let shown = MediaBinPanel.filter(tiles, mediaIDs: inPlaylist)
        XCTAssertEqual(shown.map(\.id), ["color:black", "media:\(video.id)"])
        XCTAssertEqual(MediaBinPanel.filter(tiles, mediaIDs: nil).count, 3)
        XCTAssertEqual(shown.last?.mediaID, video.id)
    }

    func testRenameAndRemoveFromMediaBin() throws {
        let (bin, image, video) = try binWithMedia()
        let playlist = try bin.addPlaylist(name: "Loops")
        try bin.addToPlaylist(itemID: video.id, playlistID: playlist.id)
        try bin.rename(itemID: image.id, name: "  Welcome slide ")
        XCTAssertEqual(bin.item(id: image.id)?.name, "Welcome slide")
        XCTAssertThrowsError(try bin.rename(itemID: image.id, name: "   "))
        try bin.removeFromPlaylist(itemID: video.id, playlistID: playlist.id)
        XCTAssertEqual(bin.library.playlists[0].itemIDs, [])
        try bin.addToPlaylist(itemID: video.id, playlistID: playlist.id)
        try bin.remove(itemID: video.id)
        XCTAssertNil(bin.item(id: video.id))
        XCTAssertEqual(bin.library.playlists[0].itemIDs, [], "removed media leaves every playlist")
    }

    func testUIIsLabelledMediaBinNotStrip() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources/PresentationApp")
        let show = try String(contentsOf: app.appendingPathComponent("MediaBinView.swift"), encoding: .utf8)
        XCTAssertTrue(show.contains("Text(\"MEDIA BIN\")"))
        XCTAssertTrue(show.contains("Picker(\"Behavior\""))
        let operatorView = try String(contentsOf: app.appendingPathComponent("OperatorView.swift"), encoding: .utf8)
        XCTAssertTrue(operatorView.contains("Text(\"Media Bin\").tag(\"Media Bin\")"))
        for name in try FileManager.default.contentsOfDirectory(atPath: app.path) where name.hasSuffix(".swift") {
            let text = try String(contentsOf: app.appendingPathComponent(name), encoding: .utf8)
            XCTAssertFalse(text.contains("BACKGROUND / MEDIA"), name)
            XCTAssertFalse(text.range(of: #"Text\("[^"]*\b[Ss]trip\b"#, options: .regularExpression) != nil, name)
        }
    }
}
