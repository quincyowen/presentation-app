import XCTest
@testable import PresentationCore

final class PrototypeTests: XCTestCase {
    func testLibraryCRUDPersistsAndSearches() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = root.appendingPathComponent("catalog.json")
        defer { try? FileManager.default.removeItem(at: root) }

        var catalog = SongCatalog.empty()
        catalog.upsert(CatalogSong(id: "grace", title: "Amazing Grace", author: "John Newton", lyrics: "Verse 1\nAmazing grace\n"))
        catalog.addSongToOrder(songID: "grace")
        try SongCatalogStore.save(catalog, to: url)

        let loaded = try SongCatalogStore.load(from: url)
        XCTAssertEqual(loaded.songs.map(\.id), ["grace"])
        XCTAssertEqual(loaded.order.count, 1)
        XCTAssertEqual(loaded.search("newton").map(\.id), ["grace"])
        XCTAssertEqual(loaded.search("SWEET").count, 0)
        XCTAssertEqual(loaded.search("amazing").map(\.title), ["Amazing Grace"])

        var edited = loaded
        edited.upsert(CatalogSong(id: "grace", title: "Amazing Grace", author: "Newton", lyrics: "Verse 1\nHow sweet the sound\n"))
        edited.upsert(CatalogSong(id: "well", title: "It Is Well", author: "Spafford", lyrics: "Verse 1\nWhen peace like a river\n"))
        try SongCatalogStore.save(edited, to: url)
        let again = try SongCatalogStore.load(from: url)
        XCTAssertEqual(again.songs.first { $0.id == "grace" }?.author, "Newton")
        XCTAssertEqual(again.search("river").map(\.id), ["well"])
        XCTAssertEqual(again.order.first?.title, "Amazing Grace")

        var deleted = again
        deleted.deleteSong(id: "grace")
        try SongCatalogStore.save(deleted, to: url)
        let afterDelete = try SongCatalogStore.load(from: url)
        XCTAssertEqual(afterDelete.songs.map(\.id), ["well"])
        XCTAssertTrue(afterDelete.order.isEmpty)
        XCTAssertTrue(afterDelete.search("grace").isEmpty)
    }

    func testFirstLaunchSeedsDemoAndLeavesAnExistingLibraryAlone() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = root.appendingPathComponent("catalog.json")
        defer { try? FileManager.default.removeItem(at: root) }

        let seeded = try SongCatalogStore.loadOrSeed(at: url)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(seeded.songs.count, 5)
        XCTAssertEqual(seeded.backgrounds.count, 2)
        XCTAssertEqual(seeded.order.count, 7)
        XCTAssertTrue(seeded.order.contains { $0.kind == "welcome" })
        XCTAssertTrue(seeded.order.contains { $0.kind == "announcement" })
        let titles = Set(seeded.songs.map(\.title))
        XCTAssertEqual(titles, [
            "Amazing Grace",
            "Holy, Holy, Holy",
            "It Is Well with My Soul",
            "Be Thou My Vision",
            "Come, Thou Fount",
        ])
        let again = try SongCatalogStore.loadOrSeed(at: url)
        XCTAssertEqual(again.songs.map(\.id), seeded.songs.map(\.id))

        var emptied = SongCatalog.empty()
        emptied.seeded = true
        let other = root.appendingPathComponent("other.json")
        try SongCatalogStore.save(emptied, to: other)
        let kept = try SongCatalogStore.loadOrSeed(at: other)
        XCTAssertTrue(kept.songs.isEmpty)
    }

    func testDemoLyricsAreThePublicDomainTexts() {
        let blob = DemoContent.catalog().songs.map(\.lyrics).joined(separator: "\n")
        XCTAssertTrue(blob.contains("Amazing grace, how sweet the sound"))
        XCTAssertTrue(blob.contains("Holy, holy, holy! Lord God Almighty"))
        XCTAssertTrue(blob.contains("When peace like a river attendeth my way"))
        XCTAssertTrue(blob.contains("Be thou my vision, O Lord of my heart"))
        XCTAssertTrue(blob.contains("Come, thou Fount of every blessing"))
        XCTAssertFalse(blob.localizedCaseInsensitiveContains("in christ alone"))
        XCTAssertFalse(blob.localizedCaseInsensitiveContains("10,000 reasons"))
        let plan = CatalogPlan.make(from: DemoContent.catalog())
        XCTAssertEqual(plan.title, "Sunday Morning")
        XCTAssertGreaterThan(plan.slides.count, 20)
        let grace = plan.slides.filter { $0.itemTitle == "Amazing Grace" && $0.sectionLabel == "Verse 1" }
        XCTAssertEqual(grace.count, 2)
        XCTAssertEqual(grace.first?.lines.count, 2)
        let well = LyricImporter.slides(from: DemoContent.itIsWell.lyrics)
        XCTAssertEqual(well.filter { $0.section == "Verse 4" }.count, 2)
        XCTAssertEqual(well.filter { $0.section == "Refrain" }.count, 1)
        XCTAssertFalse(well.contains { $0.lines.contains { $0.hasPrefix("Verse") } })
    }

    func testPastedLyricsSplitAtTwoLinesUsingLyricRules() {
        let pasted = """
        Verse 1
        [G]Alpha one
        Alpha two
        Alpha three

        Chorus
        Sing the chorus
        Sing the second line

        Bridge
        A short bridge
        """
        let slides = LyricImporter.slides(from: pasted)
        XCTAssertEqual(slides.map(\.section), ["Verse 1", "Verse 1", "Chorus", "Bridge"])
        XCTAssertEqual(slides[0].lines, ["Alpha one", "Alpha two"])
        XCTAssertEqual(slides[1].lines, ["Alpha three"])
        XCTAssertFalse(slides[0].lines.joined().contains("["))
        XCTAssertEqual(SectionTone.tone(for: slides[0].section), .verse)
        XCTAssertEqual(SectionTone.tone(for: slides[2].section), .chorus)
        XCTAssertEqual(SectionTone.tone(for: slides[3].section), .bridge)

        var rules = LyricRules(linesPerSlide: 4, maxLineLength: 12, textStyle: "upper", stripChords: true, blankLinesBreakSlides: false)
        let rendered = LyricRulesWriter.render(rules)
        XCTAssertEqual(LyricRulesFile.parse(rendered), rules)
        let styled = LyricImporter.slides(from: "Verse 1\nhello brave world today\n", rules: rules)
        XCTAssertEqual(styled.first?.lines.first, "HELLO BRAVE")
        XCTAssertTrue(styled.first?.lines.allSatisfy { $0 == $0.uppercased() } == true)
    }

    func testOperatorAdvanceBackClearAndNextPreview() {
        let lyrics = """
        Verse 1
        One
        Two
        Three
        Four

        Chorus
        Five
        Six
        """
        var catalog = SongCatalog.empty()
        catalog.organizationName = "Sample Congregation"
        catalog.upsert(CatalogSong(id: "song", title: "Grace", author: "", lyrics: lyrics))
        catalog.order = [
            ServiceOrderItem(id: "welcome", title: "Welcome", kind: "welcome", songID: nil, lines: ["Welcome", "Come in."]),
            ServiceOrderItem(id: "song-item", title: "Grace", kind: "song", songID: "song", lines: []),
        ]
        let plan = CatalogPlan.make(from: catalog)
        var session = OperatorSession(plan: plan)
        XCTAssertEqual(session.liveSlide?.lines, ["Welcome", "Come in."])
        XCTAssertEqual(session.nextSlide?.itemTitle, "Grace")
        XCTAssertNotEqual(session.previewIndex, session.liveIndex)

        session.advance()
        XCTAssertEqual(session.liveSlide?.lines, ["One", "Two"])
        XCTAssertEqual(session.nextSlide?.lines, ["Three", "Four"])

        session.clearWords()
        XCTAssertTrue(session.cleared.contains(.slide))
        XCTAssertTrue(session.cleared.contains(.lowerThird))
        XCTAssertFalse(session.cleared.contains(.background))
        XCTAssertEqual(session.nextSlide?.lines, ["Three", "Four"])

        session.clearBackground()
        XCTAssertTrue(session.cleared.contains(.background))

        session.showLogo()
        XCTAssertTrue(session.showingLogo)
        XCTAssertTrue(session.cleared.contains(.slide))
        XCTAssertFalse(session.cleared.contains(.background))

        session.clearAll()
        XCTAssertFalse(session.showingLogo)
        XCTAssertTrue(LayerKind.allCases.allSatisfy { session.cleared.contains($0) })

        session.advance()
        XCTAssertFalse(session.cleared.contains(.slide))
        XCTAssertFalse(session.showingLogo)
        XCTAssertEqual(session.liveSlide?.lines, ["Three", "Four"])
        session.advance()
        XCTAssertEqual(session.liveSlide?.sectionLabel, "Chorus")

        let end = plan.slides.count - 1
        session.go(to: end)
        XCTAssertNil(session.nextSlide)
        XCTAssertEqual(session.previewIndex, end)
        session.advance()
        XCTAssertEqual(session.liveIndex, end)
        session.back()
        XCTAssertEqual(session.liveIndex, end - 1)
        XCTAssertEqual(session.nextSlide?.lines, plan.slides[end].lines)
        session.go(to: 0)
        session.back()
        XCTAssertEqual(session.liveIndex, 0)
        session.go(to: 999)
        XCTAssertEqual(session.liveIndex, 0)
    }

    func testKeepDisplaysNeverResolvesToAPhysicalDisplay() {
        XCTAssertEqual(AudiencePlacement.resolve(requestedDisplayID: nil, keepDisplays: false), .windowed)
        XCTAssertEqual(AudiencePlacement.resolve(requestedDisplayID: "  ", keepDisplays: false), .windowed)
        XCTAssertEqual(AudiencePlacement.resolve(requestedDisplayID: "display-2", keepDisplays: false), .display("display-2"))
        XCTAssertEqual(AudiencePlacement.resolve(requestedDisplayID: "display-2", keepDisplays: true), .windowed)
        XCTAssertTrue(AudiencePlacement.keepDisplays(environment: ["PRESENTATION_KEEP_DISPLAYS": "1"]))
        XCTAssertFalse(AudiencePlacement.keepDisplays(environment: [:]))
    }
}
