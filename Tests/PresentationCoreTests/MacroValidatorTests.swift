import XCTest
@testable import PresentationCore

final class MacroValidatorTests: XCTestCase {
    func testValidMacro() {
        XCTAssertEqual(MacroValidator.problems(name: "Walk in", steps: [("go", 0), ("clear", 2.5)]), [])
        XCTAssertEqual(MacroValidator.problems(name: " ", steps: []), ["Name is required", "Add at least one step"])
    }

    func testStepProblems() {
        XCTAssertEqual(MacroValidator.problems(name: "X", steps: [(" ", 0), ("go", -1), ("go", 3601), ("go", 3600)]), ["Step 1 has no action", "Step 2 has a negative delay", "Step 3 waits more than an hour"])
        XCTAssertEqual(MacroValidator.problems(name: "X", steps: [("", -5)]), ["Step 1 has no action"])
    }
}
