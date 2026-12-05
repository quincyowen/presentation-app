import XCTest
@testable import PresentationCore

final class SectionNameParseTests: XCTestCase {
    func testStandardNames() {
        XCTAssertEqual(SectionNameParse.standardName("V1"), "Verse 1")
        XCTAssertEqual(SectionNameParse.standardName("verse 2"), "Verse 2")
        XCTAssertEqual(SectionNameParse.standardName(" CHORUS "), "Chorus")
        XCTAssertEqual(SectionNameParse.standardName("pre chorus 2"), "Pre-Chorus 2")
        XCTAssertEqual(SectionNameParse.standardName("pre-chorus"), "Pre-Chorus")
        XCTAssertEqual(SectionNameParse.standardName("C2"), "Chorus 2")
        XCTAssertEqual(SectionNameParse.standardName("Ending"), "Outro")
        XCTAssertEqual(SectionNameParse.standardName("tag 3"), "Tag 3")
    }

    func testUnknownNames() {
        XCTAssertNil(SectionNameParse.standardName("solo"))
        XCTAssertNil(SectionNameParse.standardName(""))
        XCTAssertNil(SectionNameParse.standardName("12"))
        XCTAssertEqual(SectionNameParse.standardName("b"), "Bridge")
    }
}
