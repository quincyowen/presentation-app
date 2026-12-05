import XCTest
@testable import PresentationCore

final class LyricSectionsTests: XCTestCase {
    func testHeadersStartSections() {
        XCTAssertEqual(LyricSections.split("[Verse 1]\nAmazing grace\nhow sweet\n\n[Chorus]\nMy chains\n\n"), [LyricSection(label: "Verse 1", lines: ["Amazing grace", "how sweet"]), LyricSection(label: "Chorus", lines: ["My chains"])])
        XCTAssertEqual(LyricSections.split("verse2:\nLine"), [LyricSection(label: "Verse 2", lines: ["Line"])])
    }

    func testChordsAreNotHeadersAndEmptySectionsGo() {
        XCTAssertEqual(LyricSections.split("Words first\n[Bridge]\n[C]Oh\n\nstill"), [LyricSection(label: "", lines: ["Words first"]), LyricSection(label: "Bridge", lines: ["[C]Oh", "", "still"])])
        XCTAssertEqual(LyricSections.split("[C]\nHello"), [LyricSection(label: "", lines: ["[C]", "Hello"])])
        XCTAssertEqual(LyricSections.split(""), [])
        XCTAssertEqual(LyricSections.split("[Chorus]\n\n"), [])
    }
}
