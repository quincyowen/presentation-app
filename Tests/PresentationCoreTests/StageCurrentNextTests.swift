import XCTest
@testable import PresentationCore

final class StageCurrentNextTests: XCTestCase {
    private let slides = ["Amazing grace\n how sweet ", "That saved\n\na wretch", "End"]

    func testCurrentAndNext() {
        XCTAssertEqual(StageCurrentNext.pair(slides: slides, index: 0), StagePair(current: "Amazing grace / how sweet", next: "That saved / a wretch"))
        XCTAssertEqual(StageCurrentNext.pair(slides: slides, index: 2), StagePair(current: "End", next: ""))
    }

    func testOutsideTheList() {
        XCTAssertEqual(StageCurrentNext.pair(slides: slides, index: -1), StagePair(current: "", next: "Amazing grace / how sweet"))
        XCTAssertEqual(StageCurrentNext.pair(slides: slides, index: 3), StagePair(current: "", next: ""))
        XCTAssertEqual(StageCurrentNext.pair(slides: [], index: 0), StagePair(current: "", next: ""))
        XCTAssertEqual(StageCurrentNext.pair(slides: [], index: -1), StagePair(current: "", next: ""))
    }
}
