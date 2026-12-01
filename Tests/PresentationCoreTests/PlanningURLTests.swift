import XCTest
@testable import PresentationCore

final class PlanningURLTests: XCTestCase {
    func testWebLinks() {
        XCTAssertTrue(PlanningURL.isValid("https://plans.example.org/s/1"))
        XCTAssertTrue(PlanningURL.isValid(" HTTP://host "))
    }

    func testOtherLinks() {
        XCTAssertFalse(PlanningURL.isValid("ftp://host"))
        XCTAssertFalse(PlanningURL.isValid("https://"))
        XCTAssertFalse(PlanningURL.isValid("plans.example.org"))
        XCTAssertFalse(PlanningURL.isValid(""))
    }
}
