import XCTest
@testable import PresentationCore

final class PDFPathTests: XCTestCase {
    func testAllowedPaths() {
        XCTAssertTrue(PDFPath.isAllowed("/Users/me/Desktop/plan.pdf"))
        XCTAssertTrue(PDFPath.isAllowed("/tmp/A.PDF"))
    }

    func testRejectedPaths() {
        XCTAssertFalse(PDFPath.isAllowed("plan.pdf"))
        XCTAssertFalse(PDFPath.isAllowed("/tmp/plan.txt"))
        XCTAssertFalse(PDFPath.isAllowed("/tmp/../etc/x.pdf"))
        XCTAssertFalse(PDFPath.isAllowed(""))
    }
}
