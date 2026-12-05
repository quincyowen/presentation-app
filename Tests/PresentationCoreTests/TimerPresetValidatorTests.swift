import XCTest
@testable import PresentationCore

final class TimerPresetValidatorTests: XCTestCase {
    func testValid() {
        XCTAssertEqual(TimerPresetValidator.problems(name: "Sermon", minutes: 30, mode: "countdown", existing: ["Welcome"]), [])
        XCTAssertEqual(TimerPresetValidator.problems(name: " sermon ", minutes: 30, mode: "Elapsed", existing: ["Sermon"]), ["A timer named \"sermon\" already exists"])
    }

    func testProblems() {
        XCTAssertEqual(TimerPresetValidator.problems(name: "", minutes: 0, mode: "UntilTime", existing: []), ["Name is required", "Minutes must be from 1 to 600"])
        XCTAssertEqual(TimerPresetValidator.problems(name: "A", minutes: 601, mode: " loop ", existing: []), ["Minutes must be from 1 to 600", "Unknown mode: loop"])
    }
}
