import XCTest
@testable import PresentationCore

final class PropStateTests: XCTestCase {
    func testApply() {
        XCTAssertEqual(PropState.apply(active: ["Logo"], prop: "Countdown", action: .on), ["Countdown", "Logo"])
        XCTAssertEqual(PropState.apply(active: ["Logo", "Logo"], prop: "Logo", action: .off), [])
        XCTAssertEqual(PropState.apply(active: ["Logo"], prop: " Bug ", action: .toggle), ["Bug", "Logo"])
        XCTAssertEqual(PropState.apply(active: ["Bug", "Logo"], prop: "Bug", action: .toggle), ["Logo"])
        XCTAssertEqual(PropState.apply(active: ["Logo", "Logo"], prop: "  ", action: .on), ["Logo"])
        XCTAssertEqual(PropState.apply(active: ["Logo"], prop: "Logo", action: .on), ["Logo"])
    }

    func testClearAll() {
        XCTAssertEqual(PropState.clearAll(active: ["Logo", "Countdown", "Bug", "Logo"], keep: ["Logo"]), ["Logo"])
        XCTAssertEqual(PropState.clearAll(active: ["Logo"], keep: []), [])
    }
}
