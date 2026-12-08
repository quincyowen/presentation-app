import XCTest
@testable import PresentationCore

final class BackgroundLayerPanelTests: XCTestCase {
    private let colors = [
        BackgroundResolver.black,
        GradientBackground(id: "midnight", name: "Midnight", top: RGBAColor(r: 0.1, g: 0.1, b: 0.3, a: 1), bottom: .black),
        GradientBackground(id: "ember", name: "Ember", top: RGBAColor(r: 0.4, g: 0.2, b: 0.1, a: 1), bottom: .black),
    ]
    private let media = [
        BackgroundMediaChoice(id: "m1", name: "Cross Hill", path: "/m/cross.jpg", isVideo: false),
        BackgroundMediaChoice(id: "m2", name: "Clouds Loop", path: "/m/clouds.mp4", isVideo: true),
    ]

    func testLiveLabelNamesTheLiveBackgroundOrNone() {
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: false, colorName: "Ember", colorID: "ember")), "Background: Ember")
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: false, mediaPath: "/m/cross.jpg", mediaName: "Cross Hill", colorName: "Ember")), "Background: Cross Hill")
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: false, mediaPath: "/m/unnamed.png")), "Background: unnamed.png")
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: true, mediaPath: "/m/cross.jpg", mediaName: "Cross Hill", colorName: "Ember")), "Background: None")
    }

    func testTilesAreColorsThenUserMediaWithNoGeneratedLooks() {
        let tiles = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: false, colorName: "Black", colorID: "black"), colors: colors, media: media)
        XCTAssertEqual(tiles.map(\.id), ["color:black", "color:midnight", "color:ember", "media:m1", "media:m2"])
        XCTAssertEqual(tiles.map(\.kind), [.color, .color, .color, .image, .video])
    }

    func testOnlyTheLiveTileIsMarked() {
        let color = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: false, colorName: "Ember", colorID: "ember"), colors: colors, media: media)
        XCTAssertEqual(color.filter(\.isLive).map(\.id), ["color:ember"])
        let video = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: false, mediaPath: "/m/clouds.mp4", mediaIsVideo: true, colorName: "Ember", colorID: "ember"), colors: colors, media: media)
        XCTAssertEqual(video.filter(\.isLive).map(\.id), ["media:m2"])
        let cleared = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: true, colorID: "ember"), colors: colors, media: media)
        XCTAssertTrue(cleared.allSatisfy { !$0.isLive })
    }

    func testLayerStatusesShowEachLayerState() {
        let live = BackgroundLayerPanel.layerStatuses(background: BackgroundLayerState(cleared: false, colorName: "Midnight", colorID: "midnight"), slideCleared: false, hasSlide: true, logoShowing: false)
        XCTAssertEqual(live.map(\.detail), ["Midnight", "Showing", "Hidden"])
        XCTAssertEqual(live.map(\.isLive), [true, true, false])
        let cleared = BackgroundLayerPanel.layerStatuses(background: BackgroundLayerState(cleared: true, colorName: "Midnight"), slideCleared: true, hasSlide: true, logoShowing: true)
        XCTAssertEqual(cleared.map(\.detail), ["Cleared", "Cleared", "Showing"])
        XCTAssertEqual(cleared.map(\.isLive), [false, false, true])
    }
}

final class BackgroundResolverTests: XCTestCase {
    private func catalog() -> SongCatalog {
        var c = SongCatalog.empty()
        c.backgrounds = [
            GradientBackground(id: "midnight", name: "Midnight", top: RGBAColor(r: 0.1, g: 0.2, b: 0.4, a: 1), bottom: .black),
            GradientBackground(id: "ember", name: "Ember", top: RGBAColor(r: 0.4, g: 0.2, b: 0.1, a: 1), bottom: .black),
        ]
        c.activeBackgroundID = "midnight"
        return c
    }

    private func resolve(_ c: SongCatalog, cleared: Bool = false, exists: Bool = true) -> LiveBackground {
        BackgroundResolver.resolve(catalog: c, itemIndex: nil, slideID: nil, cleared: cleared, fileExists: { _ in exists })
    }

    private let mediaPaths = ["a": "/m/a.mp4", "b": "/m/b.heic"]

    func testEveryTileIDResolvesToItselfAsLive() {
        let c = catalog()
        for tile in ["color:black", "color:midnight", "color:ember", "media:a", "media:b"] {
            let next = BackgroundResolver.choosing(tileID: tile, catalog: c, itemIndex: nil, slideID: nil, mediaPath: { mediaPaths[$0] })
            let live = resolve(try! XCTUnwrap(next))
            let id = live.tileID(mediaItemID: { path in mediaPaths.first { $0.value == path }?.key })
            XCTAssertEqual(id, tile, "the strip says \(tile) is live, the renderer must agree")
        }
    }

    func testRenderedColorsAreTheChosenTilesColors() {
        let next = BackgroundResolver.choosing(tileID: "color:ember", catalog: catalog(), itemIndex: nil, slideID: nil, mediaPath: { _ in nil })!
        let live = resolve(next)
        XCTAssertEqual(live.top, RGBAColor(r: 0.4, g: 0.2, b: 0.1, a: 1))
        let black = resolve(BackgroundResolver.choosing(tileID: "color:black", catalog: next, itemIndex: nil, slideID: nil, mediaPath: { _ in nil })!)
        XCTAssertEqual(black.top, .black)
        XCTAssertEqual(black.bottom, .black)
    }

    func testMediaTilesAreVideoOrImageByExtension() {
        for (path, video) in [("/m/a.mp4", true), ("/m/a.mov", true), ("/m/a.m4v", true), ("/m/a.jpg", false), ("/m/a.png", false), ("/m/a.heic", false)] {
            var c = catalog()
            c.liveBackground = LiveBackgroundChoice(kind: .media, id: "x", mediaPath: path)
            XCTAssertEqual(resolve(c).source, .media(path: path, isVideo: video), path)
        }
    }

    func testClearedWinsAndSurvivesSlideChanges() {
        var c = catalog()
        c.liveBackground = LiveBackgroundChoice(kind: .media, id: "a", mediaPath: "/m/a.mp4")
        XCTAssertEqual(resolve(c, cleared: true).source, .none)
        // Another slide, same service-wide choice: same background.
        let first = BackgroundResolver.resolve(catalog: c, itemIndex: 0, slideID: "s1", cleared: false, fileExists: { _ in true })
        let second = BackgroundResolver.resolve(catalog: c, itemIndex: 1, slideID: "s2", cleared: false, fileExists: { _ in true })
        XCTAssertEqual(first, second)
    }

    func testMissingMediaFallsBackToTheActiveColorNeverBlank() {
        var c = catalog()
        c.liveBackground = LiveBackgroundChoice(kind: .media, id: "a", mediaPath: "/m/gone.mp4")
        XCTAssertEqual(resolve(c, exists: false).source, .color(id: "midnight"))
    }

    func testPickingAColorClearsPerSlideAndPerItemMedia() {
        var c = catalog()
        c.slideMedia = ["s1": "/m/a.mp4"]
        c.order = [ServiceOrderItem(id: "i", title: "Song", kind: "song", songID: nil, lines: [], mediaPath: "/m/b.heic")]
        let next = BackgroundResolver.choosing(tileID: "color:ember", catalog: c, itemIndex: 0, slideID: "s1", mediaPath: { _ in nil })!
        let live = BackgroundResolver.resolve(catalog: next, itemIndex: 0, slideID: "s1", cleared: false, fileExists: { _ in true })
        XCTAssertEqual(live.source, .color(id: "ember"))
    }

    func testUnknownTilesAreRejected() {
        XCTAssertNil(BackgroundResolver.choosing(tileID: "motion:embers", catalog: catalog(), itemIndex: nil, slideID: nil, mediaPath: { _ in nil }))
        XCTAssertNil(BackgroundResolver.choosing(tileID: "media:zzz", catalog: catalog(), itemIndex: nil, slideID: nil, mediaPath: { _ in nil }))
    }
}
