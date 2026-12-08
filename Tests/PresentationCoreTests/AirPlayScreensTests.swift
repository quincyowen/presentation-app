import XCTest
@testable import PresentationCore

final class AirPlayScreensTests: XCTestCase {
    func testAirPlayOutputsGetAScreenWindowLikeCabledScreens() {
        XCTAssertTrue(OutputWindowPolicy.needsWindow(.airPlay))
        XCTAssertTrue(OutputWindowPolicy.needsScreen(.airPlay))
        XCTAssertTrue(OutputWindowPolicy.needsWindow(.physicalDisplay))
        XCTAssertFalse(OutputWindowPolicy.needsWindow(.ndiFull))
    }

    func testRoutingNeverConvertsAnNDIOrHardwareOutput() {
        for kind in [OutputKind.ndiFull, .ndiHX3, .decklink, .aja] {
            XCTAssertFalse(AirPlayRouteGuard.canRoute(kind), "\(kind) must keep sending")
        }
        XCTAssertTrue(AirPlayRouteGuard.canRoute(.airPlay))
    }

    func testTheScreenThatJoinsAfterPickingAirPlayGetsTheOutput() {
        let before: Set<String> = ["builtin"]
        let now = [
            ScreenFact(id: "builtin", name: "Color LCD", builtIn: true),
            ScreenFact(id: "tv", name: "Sanctuary TV", builtIn: false),
        ]
        XCTAssertEqual(AirPlayAttach.newScreen(before: before, now: now)?.id, "tv")
        XCTAssertNil(AirPlayAttach.newScreen(before: ["builtin", "tv"], now: now))
        XCTAssertNil(AirPlayAttach.newScreen(before: [], now: [ScreenFact(id: "builtin", name: "Color LCD", builtIn: true)]))
        XCTAssertEqual(AirPlayAttach.externalScreens(now).map(\.id), ["tv"])
    }
}
