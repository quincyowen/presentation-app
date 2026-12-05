import XCTest
#if canImport(PDFKit)
import PDFKit
#endif
@testable import PresentationCore

final class SlideImportPlanTests: XCTestCase {
    func testPlannerPicksPDFPowerPointAndSkipsKeynoteLaunch() {
        XCTAssertEqual(SlideImportPlan.choose(fileExtension: "pdf"), .pdfPages)
        XCTAssertEqual(SlideImportPlan.choose(fileExtension: "PPTX"), .powerpoint)
        XCTAssertEqual(SlideImportPlan.choose(fileExtension: "key"), .keynoteExportRequired)
        XCTAssertEqual(SlideImportPlan.choose(fileExtension: "kth"), .keynoteExportRequired)
        XCTAssertTrue(SlideImportPlan.keynoteSkipped.contains("not opened"))
    }

    #if canImport(PDFKit)
    func testPDFPagesBecomeImageFiles() throws {
        let document = PDFDocument()
        let page = PDFPage()
        document.insert(page, at: 0)
        let pdf = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("slides-\(UUID().uuidString).pdf")
        XCTAssertTrue(document.write(to: pdf))
        let folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("slides-\(UUID().uuidString)", isDirectory: true)
        let images = try PDFPageImages.writePages(of: pdf, into: folder, width: 640)
        XCTAssertEqual(images.count, 1)
        XCTAssertEqual(images[0].pathExtension, "png")
        XCTAssertGreaterThan(try Data(contentsOf: images[0]).count, 100)
        try? FileManager.default.removeItem(at: pdf)
        try? FileManager.default.removeItem(at: folder)
    }

    func testThreePDFPagesBecomeThreeImages() throws {
        let document = PDFDocument()
        for _ in 0..<3 { document.insert(PDFPage(), at: document.pageCount) }
        let pdf = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pages-\(UUID().uuidString).pdf")
        XCTAssertTrue(document.write(to: pdf))
        let folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pages-\(UUID().uuidString)", isDirectory: true)
        let images = try PDFPageImages.writePages(of: pdf, into: folder, width: 320)
        XCTAssertEqual(images.count, 3)
        XCTAssertEqual(images.map(\.lastPathComponent), ["page-001.png", "page-002.png", "page-003.png"])
        try? FileManager.default.removeItem(at: pdf)
        try? FileManager.default.removeItem(at: folder)
    }

    func testAFileThatIsNotAPDFIsRefused() throws {
        let pdf = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("empty-\(UUID().uuidString).pdf")
        try Data("not a pdf".utf8).write(to: pdf)
        let folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("empty-\(UUID().uuidString)", isDirectory: true)
        XCTAssertThrowsError(try PDFPageImages.writePages(of: pdf, into: folder))
        try? FileManager.default.removeItem(at: pdf)
    }
    #endif
}
