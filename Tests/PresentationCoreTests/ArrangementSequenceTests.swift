import XCTest
@testable import PresentationCore

final class ArrangementSequenceTests: XCTestCase {
    func testOrderRepeatsAndCase() {
        let sections = ["Verse 1": ["A", "B"], "Chorus": ["C"], "Bridge": ["D"]]
        let out = ArrangementSequence.expand(order: ["Verse 1", " chorus x2 ", "Tag", "Bridge", "CHORUS"], sections: sections)
        XCTAssertEqual(out.map { $0.label }, ["Verse 1", "Chorus", "Chorus", "Bridge", "Chorus"])
        XCTAssertEqual(out.first, ArrangedSection(label: "Verse 1", lines: ["A", "B"]))
        XCTAssertEqual(out.last?.lines, ["C"])
    }

    func testBadSuffixesAndExactKeys() {
        XCTAssertEqual(ArrangementSequence.expand(order: ["", "x2", "Chorus x0", "Chorus x12"], sections: ["Chorus": ["C"]]), [])
        let both = ["Chorus": ["c"], "chorus": ["lower"]]
        XCTAssertEqual(ArrangementSequence.expand(order: ["chorus"], sections: both).map { $0.lines }, [["lower"]])
        XCTAssertEqual(ArrangementSequence.expand(order: ["CHORUS X3"], sections: both).map { $0.lines }, [["c"], ["c"], ["c"]])
    }
}
