import XCTest
@testable import PresentationCore

final class ZipSafetyEdgeTests: XCTestCase {

    func testRejectsBackslashesAndColons() {
        XCTAssertFalse(ZipSafety.isSafeEntry("ppt\\slides\\slide1.xml"))
        XCTAssertFalse(ZipSafety.isSafeEntry("\\evil.xml"))
        XCTAssertFalse(ZipSafety.isSafeEntry("C:/evil.xml"))
        XCTAssertFalse(ZipSafety.isSafeEntry("ppt/sl:ide.xml"))
    }

    func testRejectsEmptySegments() {
        XCTAssertFalse(ZipSafety.isSafeEntry(""))
        XCTAssertFalse(ZipSafety.isSafeEntry("ppt//slide.xml"))
        XCTAssertFalse(ZipSafety.isSafeEntry("ppt/"))
        XCTAssertFalse(ZipSafety.isSafeEntry("/ppt/slide.xml"))
    }

    func testRejectsParentSegmentsAnywhere() {
        XCTAssertFalse(ZipSafety.isSafeEntry(".."))
        XCTAssertFalse(ZipSafety.isSafeEntry("ppt/../../x.xml"))
        XCTAssertFalse(ZipSafety.isSafeEntry("ppt/slides/.."))
        XCTAssertTrue(ZipSafety.isSafeEntry("ppt/..slides/x.xml"))
        XCTAssertTrue(ZipSafety.isSafeEntry("ppt/slides../x.xml"))
    }

    func testAcceptsNormalEntries() {
        XCTAssertTrue(ZipSafety.isSafeEntry("[Content_Types].xml"))
        XCTAssertTrue(ZipSafety.isSafeEntry("ppt/media/image 1.png"))
        XCTAssertTrue(ZipSafety.isSafeEntry("docProps/app.xml"))
    }

    func testListingSkipsHeaderAndTotal() {
        let listing = """
        Length      Date    Time    Name
        ---------  ---------- -----   ----
             1234  11-20-2026 12:00   ppt/slides/slide1.xml
               56  11-20-2026 12:01   ppt/media/image 1.png
        ---------                     -------
             1290                     2 files
        """
        let entries = ZipSafety.entries(fromListing: listing)
        XCTAssertEqual(entries.map(\.name), ["ppt/slides/slide1.xml", "ppt/media/image 1.png"])
        XCTAssertEqual(entries.map(\.bytes), [1234, 56])
    }

    func testMaxSizeIs256MiB() {
        XCTAssertEqual(ZipSafety.maxUncompressedBytes, 268_435_456)
    }

}
