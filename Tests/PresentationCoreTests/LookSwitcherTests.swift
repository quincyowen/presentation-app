import XCTest
@testable import PresentationCore

final class LookSwitcherTests: XCTestCase {
    private let looks = ["Sunday", "Youth", "Stream Only"]

    func testMatchByName() {
        XCTAssertEqual(LookSwitcher.match(" youth ", looks: looks), "Youth")
        XCTAssertNil(LookSwitcher.match("stream", looks: looks))
        XCTAssertNil(LookSwitcher.match("", looks: looks))
    }

    func testStepWrapsBothWays() {
        XCTAssertEqual(LookSwitcher.step(from: "Youth", looks: looks, by: 1), "Stream Only")
        XCTAssertEqual(LookSwitcher.step(from: "Stream Only", looks: looks, by: 1), "Sunday")
        XCTAssertEqual(LookSwitcher.step(from: "sunday", looks: looks, by: -1), "Stream Only")
        XCTAssertEqual(LookSwitcher.step(from: "Youth", looks: looks, by: -4), "Sunday")
        XCTAssertEqual(LookSwitcher.step(from: nil, looks: looks, by: 1), "Sunday")
        XCTAssertEqual(LookSwitcher.step(from: "Nope", looks: looks, by: -1), "Stream Only")
        XCTAssertNil(LookSwitcher.step(from: "Youth", looks: [], by: 1))
    }
}
