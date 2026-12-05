import XCTest
@testable import PresentationCore

final class StageLayoutsTests: XCTestCase {
    func testValidLayout() {
        XCTAssertEqual(StageLayouts.problems(StageLayout(name: "Pastor", zones: ["currentSlide", "nextSlide", "clock"])), [])
        XCTAssertEqual(StageLayouts.problems(StageLayout(name: "Band", zones: ["timer", "message", "notes"])), [])
    }

    func testProblemsInOrder() {
        XCTAssertEqual(StageLayouts.problems(StageLayout(name: " ", zones: [])), ["Name is required", "Add at least one zone"])
        XCTAssertEqual(StageLayouts.problems(StageLayout(name: "Band", zones: ["clock", "lyrics", "clock", "notes"])), ["Unknown zone: lyrics", "Duplicate zone: clock"])
    }
}
