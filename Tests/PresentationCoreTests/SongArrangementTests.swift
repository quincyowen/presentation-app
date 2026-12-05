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
    }
}
