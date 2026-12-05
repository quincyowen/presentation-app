import XCTest
@testable import PresentationCore

final class HandoffBannerTests: XCTestCase {
    func testAutoAndAsk() {
        XCTAssertEqual(HandoffBanner.make(lostName: " Main ", targetName: "Chapel", secondsLeft: 5, policy: "auto"), HandoffBannerModel(text: "Main is down. Moving to Chapel in 5s.", buttons: ["Cancel"], tone: "warning"))
        XCTAssertEqual(HandoffBanner.make(lostName: "Main", targetName: "Chapel", secondsLeft: 0, policy: "AUTO"), HandoffBannerModel(text: "Main moved to Chapel.", buttons: ["Undo"], tone: "info"))
        XCTAssertEqual(HandoffBanner.make(lostName: "Main", targetName: "Chapel", secondsLeft: 5, policy: " ask "), HandoffBannerModel(text: "Main is down. Move to Chapel?", buttons: ["Move", "Ignore"], tone: "warning"))
    }

    func testNoBackupAndOff() {
        XCTAssertEqual(HandoffBanner.make(lostName: "", targetName: nil, secondsLeft: 5, policy: "auto"), HandoffBannerModel(text: "Output is down. No backup output available.", buttons: ["Dismiss"], tone: "error"))
        XCTAssertEqual(HandoffBanner.make(lostName: "Main", targetName: " ", secondsLeft: 5, policy: "ask"), HandoffBannerModel(text: "Main is down. No backup output available.", buttons: ["Dismiss"], tone: "error"))
        XCTAssertEqual(HandoffBanner.make(lostName: "Main", targetName: "Chapel", secondsLeft: 5, policy: "off"), HandoffBannerModel(text: "Main is down.", buttons: ["Dismiss"], tone: "error"))
    }
}
