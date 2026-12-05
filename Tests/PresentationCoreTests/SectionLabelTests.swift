import XCTest
@testable import PresentationCore

final class SectionLabelTests: XCTestCase {
    func testHeadersAreTidied() {
        XCTAssertEqual(SectionLabel.normalize("[VERSE 1]"), "Verse 1")
        XCTAssertEqual(SectionLabel.normalize("verse1:"), "Verse 1")
        XCTAssertEqual(SectionLabel.normalize("  pre   chorus "), "Pre Chorus")
    }

    func testPlainAndEmptyLabels() {
        XCTAssertEqual(SectionLabel.normalize("CHORUS"), "Chorus")
        XCTAssertEqual(SectionLabel.normalize(""), "")
        XCTAssertEqual(SectionLabel.normalize("[]"), "")
    }
}
