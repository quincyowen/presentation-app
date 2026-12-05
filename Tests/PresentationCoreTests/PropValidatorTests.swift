import XCTest
@testable import PresentationCore

final class PropValidatorTests: XCTestCase {
    func testValid() {
        XCTAssertEqual(PropValidator.problems(name: "Logo", kind: "logo", autoHideSeconds: nil, existing: []), [])
        XCTAssertEqual(PropValidator.problems(name: "Nursery", kind: "Alert", autoHideSeconds: 30, existing: ["logo"]), [])
        XCTAssertEqual(PropValidator.problems(name: String(repeating: "a", count: 41), kind: "text", autoHideSeconds: 3600, existing: []), ["Name must be 40 characters or fewer"])
    }

    func testProblems() {
        XCTAssertEqual(PropValidator.problems(name: " logo ", kind: "logo", autoHideSeconds: nil, existing: ["Logo"]), ["A Prop named \"logo\" already exists"])
        XCTAssertEqual(PropValidator.problems(name: "", kind: "movie", autoHideSeconds: 0, existing: []), ["Name is required", "Unknown kind: movie", "Auto-hide must be from 1 to 3600 seconds"])
    }
}
