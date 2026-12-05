import XCTest
@testable import PresentationCore

final class AccessibilityLabelsTests: XCTestCase {
    func testOutputs() {
        XCTAssertEqual(AccessibilityLabels.output(name: " Main ", kind: "NDI", enabled: true, available: true), "Main, NDI")
        XCTAssertEqual(AccessibilityLabels.output(name: "", kind: " ", enabled: false, available: false), "Unnamed output, unknown type, off, not available")
        XCTAssertEqual(AccessibilityLabels.output(name: "Lobby", kind: "AirPlay", enabled: true, available: false), "Lobby, AirPlay, not available")
    }

    func testSlides() {
        XCTAssertEqual(AccessibilityLabels.slide(index: 0, count: 5, text: "Amazing\ngrace", isLive: true), "Slide 1 of 5, Amazing grace, live")
        XCTAssertEqual(AccessibilityLabels.slide(index: 4, count: 5, text: "  ", isLive: false), "Slide 5 of 5, blank")
        XCTAssertEqual(AccessibilityLabels.slide(index: 0, count: 0, text: "x", isLive: false), "No slides")
    }
}
