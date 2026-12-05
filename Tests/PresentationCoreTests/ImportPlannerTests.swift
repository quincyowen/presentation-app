import XCTest
@testable import PresentationCore

final class ImportPlannerTests: XCTestCase {
    func testKinds() {
        XCTAssertEqual(ImportPlanner.plan(fileName: "Sermon.pdf", pageCount: 12), ImportPlan(kind: "pdf", slides: 12, warning: nil))
        XCTAssertEqual(ImportPlanner.plan(fileName: "Deck.PPTX", pageCount: 30), ImportPlan(kind: "powerpoint", slides: 30, warning: nil))
        XCTAssertEqual(ImportPlanner.plan(fileName: "Talk.key", pageCount: 8), ImportPlan(kind: "keynote", slides: 8, warning: "Keynote files are converted to PDF first"))
        XCTAssertEqual(ImportPlanner.plan(fileName: "photo.HEIC", pageCount: nil), ImportPlan(kind: "image", slides: 1, warning: nil))
    }

    func testWarnings() {
        XCTAssertEqual(ImportPlanner.plan(fileName: "notes.docx", pageCount: 3), ImportPlan(kind: "unsupported", slides: 0, warning: "Can't import .docx files"))
        XCTAssertEqual(ImportPlanner.plan(fileName: "noext", pageCount: nil), ImportPlan(kind: "unsupported", slides: 0, warning: "Can't import files without an extension"))
        XCTAssertEqual(ImportPlanner.plan(fileName: "big.pdf", pageCount: 250), ImportPlan(kind: "pdf", slides: 250, warning: "Large file: 250 slides"))
        XCTAssertEqual(ImportPlanner.plan(fileName: "x.key", pageCount: nil), ImportPlan(kind: "keynote", slides: 0, warning: "Page count unknown"))
        XCTAssertEqual(ImportPlanner.plan(fileName: "x.pdf", pageCount: -3), ImportPlan(kind: "pdf", slides: 0, warning: nil))
    }
}
