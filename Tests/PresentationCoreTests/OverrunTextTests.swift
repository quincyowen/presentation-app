import XCTest
@testable import PresentationCore

final class OverrunTextTests: XCTestCase {
    func testOnTime() {
        XCTAssertEqual(OverrunText.text(name: "Sermon", overrunSeconds: 0), "Sermon is on time")
        XCTAssertEqual(OverrunText.text(name: "Sermon", overrunSeconds: -4), "Sermon is on time")
        XCTAssertEqual(OverrunText.text(name: "Sermon", overrunSeconds: 0.9), "Sermon is on time")
    }

    func testOver() {
        XCTAssertEqual(OverrunText.text(name: "Sermon", overrunSeconds: 45.7), "Sermon is over by 45 sec")
        XCTAssertEqual(OverrunText.text(name: " ", overrunSeconds: 60), "Timer is over by 1:00")
        XCTAssertEqual(OverrunText.text(name: "Offering", overrunSeconds: 125), "Offering is over by 2:05")
        XCTAssertEqual(OverrunText.text(name: "Service", overrunSeconds: 3725), "Service is over by 1:02:05")
    }
}
