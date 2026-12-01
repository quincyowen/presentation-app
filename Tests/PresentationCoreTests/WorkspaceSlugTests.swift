import XCTest
@testable import PresentationCore

final class WorkspaceSlugTests: XCTestCase {
    func testGoodSlugs() {
        XCTAssertTrue(WorkspaceSlug.isValid("sunday"))
        XCTAssertTrue(WorkspaceSlug.isValid("youth-2027"))
        XCTAssertTrue(WorkspaceSlug.isValid(String(repeating: "a", count: 40)))
    }

    func testBadSlugs() {
        XCTAssertFalse(WorkspaceSlug.isValid(""))
        XCTAssertFalse(WorkspaceSlug.isValid("Sunday"))
        XCTAssertFalse(WorkspaceSlug.isValid("a b"))
        XCTAssertFalse(WorkspaceSlug.isValid("../x"))
        XCTAssertFalse(WorkspaceSlug.isValid(String(repeating: "a", count: 41)))
        XCTAssertFalse(WorkspaceSlug.isValid("café"))
    }
}
