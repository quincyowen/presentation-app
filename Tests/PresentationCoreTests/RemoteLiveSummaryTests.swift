import XCTest
@testable import PresentationCore

final class RemoteLiveSummaryTests: XCTestCase {
    func testFullAnswer() {
        let json: JSONValue = ["liveIndex": 2, "slideCount": 12, "live": ["title": "Amazing Grace", "section": "Verse 1"], "preview": ["title": "Next song"], "cleared": ["overlay"]]
        XCTAssertEqual(RemoteLiveSummary.make(from: json), RemoteLiveSummary(title: "Amazing Grace", section: "Verse 1", position: "3 of 12", previewTitle: "Next song", clearedLayers: 1))
    }

    func testMissingAndOddAnswers() {
        XCTAssertEqual(RemoteLiveSummary.make(from: nil), RemoteLiveSummary(title: "", section: "", position: "", previewTitle: "", clearedLayers: 0))
        XCTAssertEqual(RemoteLiveSummary.make(from: ["liveIndex": 0, "slideCount": 0]).position, "")
        XCTAssertEqual(RemoteLiveSummary.make(from: ["liveIndex": -1, "slideCount": 4]).position, "")
        XCTAssertEqual(RemoteLiveSummary.make(from: ["liveIndex": 3, "slideCount": 4]).position, "4 of 4")
    }
}
