import XCTest
@testable import PresentationCore

final class LyricSectionCardsTests: XCTestCase {
    func testCardsFollowSections() {
        let sections = [LyricSection(label: "Verse 1", lines: ["a", "b", "c"]), LyricSection(label: "Chorus", lines: ["d"])]
        XCTAssertEqual(LyricSectionCards.cards(sections: sections, linesPerSlide: 2, blankLinesBreak: true), [
            LyricCard(label: "Verse 1", lines: ["a", "b"], isFirstInSection: true),
            LyricCard(label: "Verse 1", lines: ["c"], isFirstInSection: false),
            LyricCard(label: "Chorus", lines: ["d"], isFirstInSection: true),
        ])
        XCTAssertEqual(LyricSectionCards.cards(sections: [LyricSection(label: "Tag", lines: ["x", "", "y"])], linesPerSlide: 4, blankLinesBreak: true).map { $0.lines }, [["x"], ["y"]])
    }

    func testEmptySectionsMakeNoCards() {
        XCTAssertEqual(LyricSectionCards.cards(sections: [LyricSection(label: "Bridge", lines: ["", ""])], linesPerSlide: 2, blankLinesBreak: true), [])
        XCTAssertEqual(LyricSectionCards.cards(sections: [], linesPerSlide: 2, blankLinesBreak: false), [])
    }
}
