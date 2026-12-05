import AVFoundation
import CoreGraphics
import CoreVideo
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import PresentationCore

final class MediaLibraryModelTests: XCTestCase {
    func testSearchAndKindFilter() {
        var library = MediaLibrary()
        library.items = [
            makeItem(id: "still", name: "Sunrise", kind: .image),
            makeItem(id: "clip", name: "Sunrise loop", kind: .video),
            makeItem(id: "bed", name: "Pad", kind: .audio),
        ]
        XCTAssertEqual(library.search(text: "sun", kind: nil, folderID: nil, playlistID: nil).map(\.id), ["still", "clip"])
        XCTAssertEqual(library.search(text: "", kind: .audio, folderID: nil, playlistID: nil).map(\.id), ["bed"])
        XCTAssertEqual(MediaBin.kind(for: "clip.mp4"), "video")
        XCTAssertEqual(MediaBin.kind(for: "song.mp3"), "audio")
        XCTAssertEqual(MediaBin.kind(for: "notes.txt"), "image")
        XCTAssertTrue(MediaBin.videosAreMuted)
    }

    func testFoldersIncludeNestedItems() {
        var library = MediaLibrary()
        let parent = library.addFolder(name: " Service ", parentID: nil)
        let child = library.addFolder(name: "Loops", parentID: parent?.id)
        XCTAssertEqual(parent?.name, "Service")
        XCTAssertEqual(library.addFolder(name: "service", parentID: nil)?.id, parent?.id)
        library.items = [
            makeItem(id: "root", name: "Root", kind: .image, folderID: nil),
            makeItem(id: "still", name: "Welcome", kind: .image, folderID: parent?.id),
            makeItem(id: "clip", name: "Motion", kind: .video, folderID: child?.id),
        ]
        XCTAssertEqual(library.search(text: "", kind: nil, folderID: parent?.id, playlistID: nil).map(\.id), ["still", "clip"])
        XCTAssertNil(library.addFolder(name: "   ", parentID: nil))
    }

    func testPlaylistsKeepOrder() {
        var library = MediaLibrary()
        library.items = [
            makeItem(id: "a", name: "A", kind: .image),
            makeItem(id: "b", name: "B", kind: .video),
            makeItem(id: "c", name: "C", kind: .audio),
        ]
        let playlist = library.addPlaylist(name: " Pre-service ")
        XCTAssertEqual(playlist?.name, "Pre-service")
        XCTAssertTrue(library.addItem("b", toPlaylist: playlist!.id))
        XCTAssertTrue(library.addItem("a", toPlaylist: playlist!.id))
        XCTAssertTrue(library.addItem("b", toPlaylist: playlist!.id))
        XCTAssertEqual(library.playlists[0].itemIDs, ["b", "a"])
        XCTAssertTrue(library.reorder(playlist: playlist!.id, itemID: "a", to: 0))
        XCTAssertEqual(library.search(text: "", kind: nil, folderID: nil, playlistID: playlist?.id).map(\.id), ["a", "b"])
        XCTAssertFalse(library.addItem("missing", toPlaylist: playlist!.id))
    }

    func testTrimLoopScrubAndMute() {
        var settings = MediaSettings(loop: true, trimStart: 2, trimEnd: 5, scale: .fill, background: .video, transport: .playing, position: 4)
        var stepped = MediaClock.advance(settings, duration: 12, by: 2)
        XCTAssertEqual(stepped.position, 3, accuracy: 0.001)
        XCTAssertEqual(stepped.transport, .playing)
        XCTAssertTrue(stepped.muted)
        settings.loop = false
        settings.position = 4
        stepped = MediaClock.advance(settings, duration: 12, by: 2)
        XCTAssertEqual(stepped.position, 5, accuracy: 0.001)
        XCTAssertEqual(stepped.transport, .paused)
        settings.background = .still
        settings.transport = .playing
        settings.position = 3
        stepped = MediaClock.advance(settings, duration: 12, by: 4)
        XCTAssertEqual(stepped.position, 3, accuracy: 0.001)
        let scrubbed = settings.clamped(duration: 12)
        XCTAssertGreaterThanOrEqual(scrubbed.position, scrubbed.trimStart)
        XCTAssertLessThanOrEqual(scrubbed.position, scrubbed.playableEnd(duration: 12))
        XCTAssertTrue(scrubbed.muted)
    }

    func testFitFillAndStretch() {
        let fit = MediaFit.placement(contentWidth: 1600, contentHeight: 900, canvasWidth: 1000, canvasHeight: 1000, scale: .fit)
        XCTAssertEqual(fit.width, 1000, accuracy: 0.01)
        XCTAssertLessThan(fit.height, 1000)
        XCTAssertEqual(fit.y, (1000 - fit.height) / 2, accuracy: 0.01)
        let fill = MediaFit.placement(contentWidth: 1600, contentHeight: 900, canvasWidth: 1000, canvasHeight: 1000, scale: .fill)
        XCTAssertEqual(fill.height, 1000, accuracy: 0.01)
        XCTAssertGreaterThan(fill.width, 1000)
        XCTAssertLessThan(fill.x, 0)
        let stretch = MediaFit.placement(contentWidth: 1600, contentHeight: 900, canvasWidth: 1000, canvasHeight: 1000, scale: .stretch)
        XCTAssertEqual(stretch, MediaFitRect(x: 0, y: 0, width: 1000, height: 1000))
    }

    func testLogoPresetsSelectionAndToggle() {
        var logos = LogoLayerState()
        logos.logos = [
            SavedLogo(id: "wide", name: "Wide", relativePath: "Logos/wide.png", placement: .make(.fullScreen)),
            SavedLogo(id: "bug", name: "Bug", relativePath: "Logos/bug.png", placement: .make(.cornerBug)),
        ]
        XCTAssertTrue(logos.select(id: "bug"))
        XCTAssertTrue(logos.apply(preset: .cornerBug))
        XCTAssertEqual(logos.active?.placement.preset, .cornerBug)
        XCTAssertEqual(logos.active?.placement.scale ?? 0, 0.14, accuracy: 0.001)
        XCTAssertTrue(logos.setFade(fadeIn: 4, fadeOut: 99))
        XCTAssertEqual(logos.active?.placement.fadeOut ?? -1, 10, accuracy: 0.001)
        XCTAssertFalse(logos.visible)
        logos.toggle()
        XCTAssertTrue(logos.visible)
        logos.toggle()
        XCTAssertFalse(logos.visible)
        XCTAssertFalse(logos.select(id: "missing"))
        let full = LogoPlacement.make(.fullScreen)
        XCTAssertEqual(full.scale, 1)
        XCTAssertEqual(full.opacity, 1)
    }

    func testOperatorLogoKeyToggle() {
        let plan = ServicePlan(organizationName: "Sample", title: "Sunday", slides: [
            PlanSlide(id: UUID(), itemID: UUID(), itemTitle: "Song", itemType: .song, sectionLabel: "Verse", lines: ["Line"], reference: nil),
        ])
        var session = OperatorSession(plan: plan)
        session.toggleLogo()
        XCTAssertTrue(session.showingLogo)
        XCTAssertTrue(session.cleared.contains(.slide))
        session.toggleLogo()
        XCTAssertFalse(session.showingLogo)
        XCTAssertFalse(session.cleared.contains(.slide))
    }
}

final class MediaLibraryStoreTests: XCTestCase {
    private var root: URL!

    override func setUp() {
        super.setUp()
        root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pa-media-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: root)
        super.tearDown()
    }

    func testPersistenceRoundTripKeepsMuteOn() throws {
        let raw = """
        {"folders":[],"items":[{"duration":3,"folderID":null,"height":720,"id":"clip","kind":"video","name":"Clip","relativePath":"Media/clip.mp4","settings":{"background":"video","loop":true,"muted":false,"position":1,"scale":"fill","transport":"paused","trimEnd":2.5,"trimStart":0.5},"thumbnailRelativePath":null,"width":1280}],"logos":{"activeID":null,"logos":[],"visible":false},"playlists":[{"id":"pre","itemIDs":["clip"],"name":"Pre"}]}
        """
        let file = root.appendingPathComponent("media-library.json")
        try Data(raw.utf8).write(to: file)
        let store = MediaLibraryStore(root: root)
        let loaded = try store.load()
        XCTAssertTrue(loaded.items[0].settings.muted)
        XCTAssertEqual(loaded.items[0].settings.trimStart, 0.5, accuracy: 0.001)
        XCTAssertEqual(loaded.playlists[0].itemIDs, ["clip"])
        try store.save(loaded)
        let again = MediaLibraryService(root: root, probe: StubMediaProbe())
        XCTAssertEqual(again.library.items.map(\.id), ["clip"])
        XCTAssertTrue(again.library.items[0].settings.muted)
        XCTAssertEqual(again.library.playlists[0].name, "Pre")
    }

    func testImportFolderPlaylistAndDrop() throws {
        let incoming = root.appendingPathComponent("incoming/Service/Loops", isDirectory: true)
        try FileManager.default.createDirectory(at: incoming, withIntermediateDirectories: true)
        try Data("image".utf8).write(to: incoming.deletingLastPathComponent().appendingPathComponent("welcome.jpg"))
        try Data("video".utf8).write(to: incoming.appendingPathComponent("motion.mp4"))
        try Data("audio".utf8).write(to: incoming.appendingPathComponent("pad.wav"))
        try Data(#"{"duration":8,"width":1920,"height":1080}"#.utf8).write(to: incoming.appendingPathComponent("motion.mp4.facts.json"))
        let bin = MediaLibraryService(root: root.appendingPathComponent("library"), probe: StubMediaProbe())
        let imported = try bin.importURLs([incoming.deletingLastPathComponent()])
        let rows = imported["imported"] as? [[String: Any]] ?? []
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(bin.library.folders.map(\.name).sorted(), ["Loops", "Service"])
        let video = try XCTUnwrap(bin.library.items.first { $0.kind == .video })
        XCTAssertEqual(video.duration ?? 0, 8, accuracy: 0.001)
        XCTAssertEqual(video.width, 1920)
        XCTAssertEqual(video.height, 1080)
        XCTAssertTrue(video.settings.muted)
        let playlist = try bin.addPlaylist(name: "Walk in")
        try bin.addToPlaylist(itemID: video.id, playlistID: playlist.id)
        let audio = try XCTUnwrap(bin.library.items.first { $0.kind == .audio })
        try bin.addToPlaylist(itemID: audio.id, playlistID: playlist.id)
        try bin.reorderPlaylist(playlistID: playlist.id, itemID: audio.id, to: 0)
        XCTAssertEqual(bin.library.playlists[0].itemIDs, [audio.id, video.id])
        let loops = try XCTUnwrap(bin.library.folders.first { $0.name == "Loops" })
        let still = try XCTUnwrap(bin.library.items.first { $0.kind == .image })
        _ = try bin.apply(drop: MediaDrop(itemIDs: [still.id], target: .folder(loops.id)), trusted: true)
        XCTAssertEqual(bin.item(id: still.id)?.folderID, loops.id)
        let listed = bin.list(text: "pad", kind: "audio")
        let found = listed["items"] as? [[String: Any]] ?? []
        XCTAssertEqual(found.count, 1)
        XCTAssertEqual(found[0]["muted"] as? Bool, true)
    }

    func testRealPhotoAndSilentClipKeepThumbnailDurationAndMute() throws {
        let photo = root.appendingPathComponent("window.png")
        let clip = root.appendingPathComponent("loop.mp4")
        try writeSolidPNG(photo, width: 96, height: 64)
        try writeSilentClip(clip, width: 64, height: 48, frames: 15)
        let bin = MediaLibraryService(root: root.appendingPathComponent("library"), probe: AVMediaProbe())
        let dropped = try bin.importURLs([photo, clip])
        let imported = try XCTUnwrap(dropped["imported"] as? [[String: Any]])
        XCTAssertEqual(imported.count, 2)
        let still = try XCTUnwrap(bin.library.items.first { $0.kind == .image })
        let video = try XCTUnwrap(bin.library.items.first { $0.kind == .video })
        XCTAssertEqual(still.width, 96)
        XCTAssertEqual(still.height, 64)
        XCTAssertNotNil(still.thumbnailRelativePath)
        let thumb = bin.store.root.appendingPathComponent(still.thumbnailRelativePath ?? "")
        XCTAssertGreaterThan(try Data(contentsOf: thumb).count, 100)
        XCTAssertGreaterThan(video.duration ?? 0, 0.4)
        XCTAssertLessThan(video.duration ?? 0, 0.7)
        XCTAssertEqual(video.width, 64)
        XCTAssertEqual(video.height, 48)
        XCTAssertNotNil(video.thumbnailRelativePath)
        XCTAssertTrue(video.settings.muted)
        XCTAssertTrue(video.settings.loop)
        let fitted = try bin.updateSettings(id: video.id, patch: MediaSettingsPatch(loop: true, trimStart: 0.1, trimEnd: 0.4, scale: .fit))
        XCTAssertEqual(fitted.settings.trimStart, 0.1, accuracy: 0.001)
        XCTAssertEqual(fitted.settings.trimEnd ?? 0, 0.4, accuracy: 0.001)
        XCTAssertEqual(fitted.settings.scale, .fit)
        XCTAssertTrue(fitted.settings.loop)
        XCTAssertTrue(fitted.settings.muted)
        _ = try bin.importPaths([photo.path], role: "logo", trusted: true)
        XCTAssertEqual(bin.library.logos.logos.count, 1)
        _ = try bin.setLogoPreset("cornerBug")
        let faded = try bin.setLogoFade(fadeIn: 0.6, fadeOut: 0.4)
        XCTAssertEqual(faded.active?.placement.preset, .cornerBug)
        XCTAssertEqual(faded.active?.placement.fadeIn ?? 0, 0.6, accuracy: 0.001)
        XCTAssertEqual(faded.visible, false)
        let shown = bin.setLogoVisible(true)
        XCTAssertTrue(shown.visible)
        XCTAssertEqual(shown.active?.placement.preset, .cornerBug)
    }
}

final class MediaLibraryAPITests: XCTestCase {
    private var root: URL!
    private var bin: MediaLibraryService!
    private var router: ControlRouter!
    private var show: IdleShow!

    override func setUp() {
        super.setUp()
        root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pa-api-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        bin = MediaLibraryService(root: root, probe: StubMediaProbe())
        show = IdleShow()
        router = ControlRouter()
        router.control = show
        router.mediaLibrary = bin
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: root)
        super.tearDown()
    }

    func testListImportBackgroundAndLogoRoutes() throws {
        let image = root.appendingPathComponent("mark.png")
        let video = root.appendingPathComponent("bg.mov")
        let audio = root.appendingPathComponent("bed.m4a")
        try Data("png".utf8).write(to: image)
        try Data("mov".utf8).write(to: video)
        try Data("m4a".utf8).write(to: audio)
        let imported = router.handle(method: "POST", path: "/v1/media/import", body: Data(#"{"paths":["\#(image.path)","\#(video.path)","\#(audio.path)"]}"#.utf8))
        XCTAssertEqual(imported.status, 200)
        let rows = (imported.json as? [String: Any])?["imported"] as? [[String: Any]] ?? []
        XCTAssertEqual(rows.count, 3)
        XCTAssertTrue(rows.allSatisfy { $0["muted"] as? Bool == true })
        let videoID = try XCTUnwrap(rows.first { $0["kind"] as? String == "video" }?["id"] as? String)
        let audioID = try XCTUnwrap(rows.first { $0["kind"] as? String == "audio" }?["id"] as? String)
        let listed = router.handle(method: "GET", path: "/v1/media?kind=video&q=bg", body: Data())
        XCTAssertEqual(listed.status, 200)
        let matches = (listed.json as? [String: Any])?["items"] as? [[String: Any]] ?? []
        XCTAssertEqual(matches.map { $0["id"] as? String }, [videoID])
        let background = router.handle(method: "POST", path: "/v1/media/background", body: Data(#"{"id":"\#(videoID)","item":1}"#.utf8))
        XCTAssertEqual(background.status, 200)
        XCTAssertEqual((background.json as? [String: Any])?["kind"] as? String, "video")
        XCTAssertEqual((background.json as? [String: Any])?["muted"] as? Bool, true)
        XCTAssertEqual(bin.item(id: videoID)?.settings.transport, .playing)
        let rejected = router.handle(method: "POST", path: "/v1/media/background", body: Data(#"{"id":"\#(audioID)","item":0}"#.utf8))
        XCTAssertEqual(rejected.status, 400)
        let scrubbed = router.handle(method: "POST", path: "/v1/media/transport", body: Data(#"{"id":"\#(videoID)","action":"scrub","position":4}"#.utf8))
        XCTAssertEqual(scrubbed.status, 200)
        XCTAssertEqual(bin.item(id: videoID)?.settings.transport, .paused)
        XCTAssertEqual(bin.item(id: videoID)?.settings.position ?? -1, 4, accuracy: 0.001)
        XCTAssertTrue(bin.item(id: videoID)?.settings.muted == true)
        let logo = router.handle(method: "POST", path: "/v1/media/import", body: Data(#"{"path":"\#(image.path)","role":"logo"}"#.utf8))
        XCTAssertEqual(logo.status, 200)
        let first = router.handle(method: "POST", path: "/v1/logo/toggle", body: Data("{}".utf8))
        XCTAssertEqual((first.json as? [String: Any])?["visible"] as? Bool, true)
        let preset = router.handle(method: "POST", path: "/v1/logo/preset", body: Data(#"{"preset":"cornerBug"}"#.utf8))
        XCTAssertEqual(preset.status, 200)
        XCTAssertEqual(bin.library.logos.active?.placement.preset, .cornerBug)
        let second = router.handle(method: "POST", path: "/v1/logo/toggle", body: Data())
        XCTAssertEqual((second.json as? [String: Any])?["visible"] as? Bool, false)
        let missing = router.handle(method: "GET", path: "/v1/media/missing", body: Data())
        XCTAssertEqual(missing.status, 404)
    }

    func testToolRequests() {
        guard case .success(let list) = ListMediaTool.requests(["query": .string("grace"), "kind": .string("video")]) else {
            return XCTFail("expected a list request")
        }
        XCTAssertEqual(list.first?.method, "GET")
        XCTAssertTrue(list.first?.path.contains("kind=video") == true)
        XCTAssertNil(ListMediaTool.requests(["kind": .string("poster")]).value)
        guard case .success(let imported) = ImportMediaTool.requests(["path": .string("/tmp/logo.png"), "role": .string("logo")]) else {
            return XCTFail("expected an import")
        }
        XCTAssertEqual(imported.first?.path, "/v1/media/import")
        XCTAssertEqual(imported.first?.body?["role"]?.string, "logo")
        XCTAssertNil(ImportMediaTool.requests(["path": .string("../secret.png")]).value)
        guard case .success(let background) = SetBackgroundTool.requests(["id": .string("clip"), "item": .number(2)]) else {
            return XCTFail("expected a background")
        }
        XCTAssertEqual(background.first?.path, "/v1/media/background")
        XCTAssertNil(SetBackgroundTool.requests(["id": .string("clip")]).value)
        guard case .success(let toggle) = ToggleLogoTool.requests([:]) else {
            return XCTFail("expected a toggle")
        }
        XCTAssertEqual(toggle.first, APIRequest(method: "POST", path: "/v1/logo/toggle", body: .object([:])))
    }
}

private func writeSolidPNG(_ url: URL, width: Int, height: Int) throws {
    guard let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ), let image = context.makeImage() else {
        throw NSError(domain: "media", code: 1)
    }
    context.setFillColor(CGColor(red: 0.15, green: 0.35, blue: 0.7, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "media", code: 2)
    }
    CGImageDestinationAddImage(destination, context.makeImage() ?? image, nil)
    guard CGImageDestinationFinalize(destination) else { throw NSError(domain: "media", code: 3) }
}

private func writeSilentClip(_ url: URL, width: Int, height: Int, frames: Int) throws {
    if FileManager.default.fileExists(atPath: url.path) {
        try FileManager.default.removeItem(at: url)
    }
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
    ])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
    ])
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? NSError(domain: "media", code: 4) }
    writer.startSession(atSourceTime: .zero)
    var pixel: CVPixelBuffer?
    CVPixelBufferCreate(kCFAllocatorDefault, width, height, kCVPixelFormatType_32BGRA, nil, &pixel)
    guard let pixel else { throw NSError(domain: "media", code: 5) }
    for index in 0..<frames {
        while !input.isReadyForMoreMediaData {
            Thread.sleep(forTimeInterval: 0.01)
        }
        let time = CMTime(value: CMTimeValue(index), timescale: 30)
        guard adaptor.append(pixel, withPresentationTime: time) else {
            throw writer.error ?? NSError(domain: "media", code: 6)
        }
    }
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    if writer.status != .completed { throw writer.error ?? NSError(domain: "media", code: 7) }
}

private func makeItem(id: String, name: String, kind: LibraryMediaKind, folderID: String? = nil) -> MediaItem {
    MediaItem(id: id, name: name, relativePath: "Media/\(id)", kind: kind, folderID: folderID, settings: .standard(for: kind))
}

private extension Result where Failure == MCPToolError {
    var value: Success? {
        if case .success(let value) = self { return value }
        return nil
    }
}

private final class IdleShow: ShowControl {
    func apiStatus() -> [String: Any] { [:] }
    func apiLive() -> [String: Any] { [:] }
    func apiNext() {}
    func apiPrevious() {}
    func apiGo(slide: Int) {}
    func apiClearLayer(_ name: String) {}
    func apiClearAll() {}
    func apiOutputs() -> [[String: Any]] { [] }
    func apiAddOutput(_ body: [String: Any]) throws -> [String: Any] { [:] }
    func apiRemoveOutput(_ id: UUID) {}
    func apiApplyPreset(output: UUID, name: String) throws {}
    func apiPresets() -> [[String: Any]] { [] }
    func apiSetTransition(layer: String, kind: String, duration: Double) {}
    func apiSources() -> [[String: Any]] { [] }
    func apiSetLiveInput(_ body: [String: Any]) throws {}
    func apiAudioPlay(fadeIn: Double, bed: Bool) {}
    func apiAudioStop(fadeOut: Double) {}
    func apiAudioDevices() -> [[String: Any]] { [] }
    func apiSetAudioDevice(_ id: UInt32) {}
    func apiSetText(layer: String, text: String) {}
    func apiSetMask(enabled: Bool, inset: Double) {}
    func apiSetColor(layer: String, color: RGBAColor) {}
    func apiFireCue(_ id: String) throws {}
    func apiPlugins() -> [[String: Any]] { [] }
    func apiShutdown() {}
}
