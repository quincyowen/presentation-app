import XCTest
@testable import PresentationCore

final class BackgroundLayerPanelTests: XCTestCase {
    private let colors = [
        GradientBackground(id: "midnight", name: "Midnight", top: RGBAColor(r: 0.1, g: 0.1, b: 0.3, a: 1), bottom: .black),
        GradientBackground(id: "ember", name: "Ember", top: RGBAColor(r: 0.4, g: 0.2, b: 0.1, a: 1), bottom: .black),
    ]
    private let looks: [(id: String, name: String, top: RGBAColor, bottom: RGBAColor)] = [
        (id: "drift", name: "Drift", top: .black, bottom: .black),
    ]
    private let media = [
        BackgroundMediaChoice(id: "m1", name: "Cross Hill", path: "/m/cross.jpg", isVideo: false),
        BackgroundMediaChoice(id: "m2", name: "Clouds Loop", path: "/m/clouds.mp4", isVideo: true),
    ]

    func testLiveLabelNamesTheLiveBackgroundOrNone() {
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: false, motionName: "Drift")), "Background: Drift")
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: false, solidColor: true, colorName: "Ember", motionName: "Drift")), "Background: Ember")
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: false, mediaPath: "/m/cross.jpg", mediaName: "Cross Hill", solidColor: true, colorName: "Ember")), "Background: Cross Hill")
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: false, mediaPath: "/m/unnamed.png")), "Background: unnamed.png")
        XCTAssertEqual(BackgroundLayerPanel.liveLabel(BackgroundLayerState(cleared: true, mediaPath: "/m/cross.jpg", mediaName: "Cross Hill", motionName: "Drift")), "Background: None")
    }

    func testTilesListColorsMotionAndMediaInOrder() {
        let tiles = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: false, motionID: "drift"), colors: colors, motionLooks: looks, media: media)
        XCTAssertEqual(tiles.map(\.id), ["color:midnight", "color:ember", "motion:drift", "media:m1", "media:m2"])
        XCTAssertEqual(tiles.map(\.kind), [.color, .color, .motion, .image, .video])
    }

    func testOnlyTheLiveTileIsMarked() {
        let motion = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: false, motionID: "drift"), colors: colors, motionLooks: looks, media: media)
        XCTAssertEqual(motion.filter(\.isLive).map(\.id), ["motion:drift"])
        let color = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: false, solidColor: true, colorID: "ember", motionID: "drift"), colors: colors, motionLooks: looks, media: media)
        XCTAssertEqual(color.filter(\.isLive).map(\.id), ["color:ember"])
        let video = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: false, mediaPath: "/m/clouds.mp4", solidColor: true, colorID: "ember", motionID: "drift"), colors: colors, motionLooks: looks, media: media)
        XCTAssertEqual(video.filter(\.isLive).map(\.id), ["media:m2"])
        let cleared = BackgroundLayerPanel.tiles(state: BackgroundLayerState(cleared: true, motionID: "drift"), colors: colors, motionLooks: looks, media: media)
        XCTAssertTrue(cleared.allSatisfy { !$0.isLive })
    }

    func testLayerStatusesShowEachLayerState() {
        let live = BackgroundLayerPanel.layerStatuses(background: BackgroundLayerState(cleared: false, motionName: "Drift"), slideCleared: false, hasSlide: true, logoShowing: false)
        XCTAssertEqual(live.map(\.detail), ["Drift", "Showing", "Hidden"])
        XCTAssertEqual(live.map(\.isLive), [true, true, false])
        let cleared = BackgroundLayerPanel.layerStatuses(background: BackgroundLayerState(cleared: true, motionName: "Drift"), slideCleared: true, hasSlide: true, logoShowing: true)
        XCTAssertEqual(cleared.map(\.detail), ["Cleared", "Cleared", "Showing"])
        XCTAssertEqual(cleared.map(\.isLive), [false, false, true])
    }
}
