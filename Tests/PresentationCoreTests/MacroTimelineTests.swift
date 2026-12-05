import XCTest
@testable import PresentationCore

final class MacroTimelineTests: XCTestCase {
    private let steps = [MacroStep(action: "clear", delay: 0), MacroStep(action: "lights:walkin", delay: 2), MacroStep(action: " ", delay: 1.5), MacroStep(action: "go", delay: -3), MacroStep(action: " audio:bed ", delay: 0.5)]

    func testFireTimes() {
        XCTAssertEqual(MacroTimeline.fires(steps), [MacroFire(action: "clear", at: 0), MacroFire(action: "lights:walkin", at: 2), MacroFire(action: "go", at: 3.5), MacroFire(action: "audio:bed", at: 4.0)])
        XCTAssertEqual(MacroTimeline.total(steps), 4.0)
    }

    func testEmptyMacro() {
        XCTAssertEqual(MacroTimeline.fires([]), [])
        XCTAssertEqual(MacroTimeline.total([]), 0)
        XCTAssertEqual(MacroTimeline.fires([MacroStep(action: "", delay: 5), MacroStep(action: "x", delay: 1)]), [MacroFire(action: "x", at: 6)])
    }
}
