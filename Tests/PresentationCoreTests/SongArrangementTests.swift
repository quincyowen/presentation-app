import XCTest
@testable import PresentationCore

final class SongArrangementTests: XCTestCase {
    func testSectionsDragAndSlidePreviewKeepTheCCLIOnTheSong() {
        let lyrics = """
        Verse 1
        Amazing grace how sweet the sound
        That saved a wretch like me

        Chorus
        Amazing grace
        How sweet the sound
        """
        var sections = SongArrangement.sections(from: lyrics)
        XCTAssertEqual(sections.map(\.label), ["Verse 1", "Chorus"])
        sections = SongArrangement.move(sections, from: 1, to: 0)
        XCTAssertEqual(sections.map(\.label), ["Chorus", "Verse 1"])
        let rewritten = SongArrangement.lyrics(from: sections)
        let slides = SongArrangement.preview(lyrics: rewritten, rules: LyricRules(linesPerSlide: 2))
        XCTAssertEqual(slides.first?.section, "Chorus")
        XCTAssertGreaterThan(slides.count, 1)
        let song = CatalogSong(id: "grace", title: "Amazing Grace", author: "Newton", lyrics: rewritten, ccli: SongArrangement.ccli("CCLI 22025"))
        XCTAssertEqual(song.ccli, "22025")
        XCTAssertNil(SongArrangement.ccli("no number"))
        let dragged = SongArrangement.move(sections, fromOffsets: IndexSet(integer: 0), toOffset: 2)
        XCTAssertEqual(dragged.map(\.label), ["Verse 1", "Chorus"])
    }

    func testDragDropsASectionBetweenItsNeighbors() {
        let blocks = [
            SongSectionBlock(id: 0, label: "Verse 1", body: "One"),
            SongSectionBlock(id: 1, label: "Chorus", body: "Two"),
            SongSectionBlock(id: 2, label: "Bridge", body: "Three"),
        ]
        XCTAssertEqual(SongArrangement.move(blocks, fromOffsets: IndexSet(integer: 2), toOffset: 0).map(\.label), ["Bridge", "Verse 1", "Chorus"])
        XCTAssertEqual(SongArrangement.move(blocks, fromOffsets: IndexSet(integer: 0), toOffset: 0).map(\.label), ["Verse 1", "Chorus", "Bridge"])
        XCTAssertEqual(SongArrangement.move(blocks, from: 5, to: 0).map(\.label), ["Verse 1", "Chorus", "Bridge"])
    }

    func testSlidePreviewBreaksOnTheLyricRules() {
        let lyrics = "Verse 1\nLine one\nLine two\nLine three\nLine four"
        let slides = SongArrangement.preview(lyrics: lyrics, rules: LyricRules(linesPerSlide: 2))
        XCTAssertEqual(slides.count, 2)
        XCTAssertEqual(slides[0].lines.count, 2)
        XCTAssertEqual(slides[0].section, "Verse 1")
    }

    func testCCLIStaysDigitsAndIsNotAReport() {
        XCTAssertEqual(SongArrangement.ccli("  Song #4751391  "), "4751391")
        XCTAssertNil(SongArrangement.ccli(""))
        let song = CatalogSong(id: "one", title: "One", author: "", lyrics: "Verse 1\nHello", ccli: "4751391")
        XCTAssertEqual(song.ccli, "4751391")
    }
}
