import XCTest
@testable import PresentationCore

final class StageBoardTests: XCTestCase {
    func testStageShowsCurrentNextClockTimerAndMessage() {
        let slides = [
            PlanSlide(id: UUID(), itemID: UUID(), itemTitle: "Song", itemType: .song, sectionLabel: "Verse", lines: ["Amazing grace"], reference: nil),
            PlanSlide(id: UUID(), itemID: UUID(), itemTitle: "Song", itemType: .song, sectionLabel: "Chorus", lines: ["How sweet the sound"], reference: nil, itemIndex: 0),
        ]
        let board = StageBoardBuilder.make(slides: slides, liveIndex: 0, previewIndex: 1, clock: "4:55:00 PM", timer: "19:30", overrun: false, message: "Walk on")
        XCTAssertEqual(board.current, ["Amazing grace"])
        XCTAssertEqual(board.upcoming, ["How sweet the sound"])
        XCTAssertEqual(board.clock, "4:55:00 PM")
        XCTAssertEqual(board.timer, "19:30")
        XCTAssertFalse(board.overrun)
        XCTAssertEqual(board.message, "Walk on")
    }

    func testKeptDisplaysStayOffTheScreenAndTheOutputIsNamedStage() {
        let origin = StagePlacement.origin(keepDisplays: true, screenX: 100, screenY: 80)
        XCTAssertEqual(origin.x, -20000)
        XCTAssertEqual(origin.y, -20000)
        XCTAssertFalse(StagePlacement.ordersOnScreen(keepDisplays: true))
        let shown = StagePlacement.origin(keepDisplays: false, screenX: 100, screenY: 80)
        XCTAssertEqual(shown.x, 140)
        XCTAssertTrue(StagePlacement.ordersOnScreen(keepDisplays: false))
        XCTAssertEqual(StagePlacement.ndiName, "Stage")
    }

    func testAMissingSlideLeavesTheCurrentLineBlank() {
        let board = StageBoardBuilder.make(slides: [], liveIndex: 0, previewIndex: 1, clock: "10:00 AM", timer: "", overrun: false, message: "")
        XCTAssertTrue(board.current.isEmpty)
        XCTAssertTrue(board.upcoming.isEmpty)
        XCTAssertEqual(board.clock, "10:00 AM")
    }

    func testTheStageMessageStaysWithTheNextSlide() {
        let slide = PlanSlide(id: UUID(), itemID: UUID(), itemTitle: "Welcome", itemType: .header, sectionLabel: "Welcome", lines: ["Welcome"], reference: nil)
        let board = StageBoardBuilder.make(slides: [slide], liveIndex: 0, previewIndex: 3, clock: "11:00", timer: "-0:10", overrun: true, message: "Stand by")
        XCTAssertEqual(board.current, ["Welcome"])
        XCTAssertTrue(board.upcoming.isEmpty)
        XCTAssertTrue(board.overrun)
        XCTAssertEqual(board.message, "Stand by")
    }
}
