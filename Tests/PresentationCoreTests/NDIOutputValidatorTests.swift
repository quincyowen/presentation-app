import XCTest
@testable import PresentationCore

final class NDIOutputValidatorTests: XCTestCase {
    func testValid() {
        XCTAssertEqual(NDIOutputValidator.problems(name: "Main", width: 1920, height: 1080, fps: 29.97), [])
        XCTAssertEqual(NDIOutputValidator.problems(name: "X", width: 16, height: 16, fps: 23.976), [])
        XCTAssertEqual(NDIOutputValidator.problems(name: String(repeating: "a", count: 64), width: 7680, height: 4320, fps: 60), ["Name must be 63 characters or fewer"])
    }

    func testProblems() {
        XCTAssertEqual(NDIOutputValidator.problems(name: "  ", width: 1921, height: 10, fps: 12), ["Name is required", "Width must be an even number from 16 to 7680", "Height must be an even number from 16 to 4320", "Frame rate is not supported"])
        XCTAssertEqual(NDIOutputValidator.problems(name: "A", width: 7682, height: 4322, fps: 30), ["Width must be an even number from 16 to 7680", "Height must be an even number from 16 to 4320"])
    }
}
