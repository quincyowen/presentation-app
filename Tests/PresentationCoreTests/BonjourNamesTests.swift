import XCTest
@testable import PresentationCore

final class BonjourNamesTests: XCTestCase {
    func testEscapesAndConflictSuffix() {
        XCTAssertEqual(BonjourNames.display("Booth\\032Mac"), "Booth Mac")
        XCTAssertEqual(BonjourNames.display("Booth Mac (2)"), "Booth Mac")
        XCTAssertEqual(BonjourNames.display("Booth (12)"), "Booth")
    }

    func testPlainNamesAreKept() {
        XCTAssertEqual(BonjourNames.display("  Sanctuary  "), "Sanctuary")
        XCTAssertEqual(BonjourNames.display("Room (A)"), "Room (A)")
        XCTAssertEqual(BonjourNames.display("(2)"), "(2)")
        XCTAssertEqual(BonjourNames.display(""), "")
    }
}
