import XCTest
@testable import PresentationCore

final class CompanionFeedbacksTests: XCTestCase {
    private let live: JSONValue = ["layers": ["slide", "audio"], "runningCues": ["walkin"], "itemID": "i3", "overrunTimers": ["Sermon"]]

    func testActiveFeedbacks() {
        XCTAssertTrue(CompanionFeedbacks.isActive(feedback: "layer_active", options: ["layer": "audio"], live: live))
        XCTAssertTrue(CompanionFeedbacks.isActive(feedback: " Cue_Running ", options: ["id": " walkin "], live: live))
        XCTAssertTrue(CompanionFeedbacks.isActive(feedback: "item_live", options: ["id": "i3"], live: live))
        XCTAssertTrue(CompanionFeedbacks.isActive(feedback: "timer_overrun", options: ["name": "Sermon"], live: live))
    }

    func testInactiveFeedbacks() {
        XCTAssertFalse(CompanionFeedbacks.isActive(feedback: "layer_active", options: ["layer": "mask"], live: live))
        XCTAssertFalse(CompanionFeedbacks.isActive(feedback: "item_live", options: ["id": ""], live: live))
        XCTAssertFalse(CompanionFeedbacks.isActive(feedback: "timer_overrun", options: [:], live: live))
        XCTAssertFalse(CompanionFeedbacks.isActive(feedback: "dance", options: ["id": "x"], live: live))
        XCTAssertFalse(CompanionFeedbacks.isActive(feedback: "layer_active", options: ["layer": "slide"], live: nil))
    }
}
