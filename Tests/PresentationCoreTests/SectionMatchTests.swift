import XCTest
@testable import PresentationCore

final class SectionMatchTests: XCTestCase {
    func testMatches() {
        XCTAssertEqual(SectionMatch.firstIndex(of: "chorus", in: ["Verse 1", "Chorus", "Chorus"]), 1)
        XCTAssertEqual(SectionMatch.firstIndex(of: " VERSE 1 ", in: [" verse 1", "Chorus"]), 0)
    }

    func testNoMatch() {
        XCTAssertNil(SectionMatch.firstIndex(of: "Bridge", in: ["Verse 1"]))
        XCTAssertNil(SectionMatch.firstIndex(of: "", in: ["", "Chorus"]))
        XCTAssertNil(SectionMatch.firstIndex(of: "Chorus", in: []))
    }
}
