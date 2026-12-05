import XCTest
@testable import PresentationCore

final class ChartParserTests: XCTestCase {
    func testStripsInlineChords() {
        let line = ChartParser.stripChords("[G]Amazing grace how [C]sweet the [G]sound")
        XCTAssertEqual(line, "Amazing grace how sweet the sound")
        XCTAssertFalse(line.contains("["))
    }

    func testSectionsAndReflowNeverShrink() {
        let sections = ChartParser.sections(from: SamplePlan.chart)
        XCTAssertEqual(sections.map(\.label), ["VERSE 1", "VERSE 2", "VERSE 3"])
        XCTAssertEqual(sections[0].lines.count, 4)
        let slides = ChartParser.reflow(sections[0].lines, perSlide: 2)
        XCTAssertEqual(slides.count, 2)
        XCTAssertEqual(slides[0].count, 2)
        XCTAssertEqual(slides[1].count, 2)
    }

    func testSequenceRepeatsVerse() {
        let plan = SamplePlan.make(linesPerSlide: 2)
        let song = plan.slides.filter { $0.itemType == .song }
        XCTAssertGreaterThanOrEqual(song.count, 8)
        XCTAssertEqual(song.filter { $0.sectionLabel == "VERSE 1" }.count, 4)
        XCTAssertTrue(plan.slides.contains { $0.itemType == .scripture && $0.reference == "John 1:1-5" })
        XCTAssertEqual(plan.organizationName, "Sample Congregation")
    }

    func testStraightAlphaUnpremultiply() {
        let (r, g, b) = ColorMath.unpremultiply(r: 0.5, g: 0.25, b: 0, a: 0.5)
        XCTAssertEqual(r, 1, accuracy: 0.001)
        XCTAssertEqual(g, 0.5, accuracy: 0.001)
        XCTAssertEqual(b, 0, accuracy: 0.001)
    }
}

final class OperatorLogicTests: XCTestCase {
    func testReferenceParserAcceptsLooseInput() {
        let passage = ScriptureReferenceParser.parse("jn 3 16-18")
        XCTAssertEqual(passage?.book, "John")
        XCTAssertEqual(passage?.chapter, 3)
        XCTAssertEqual(passage?.startVerse, 16)
        XCTAssertEqual(passage?.endVerse, 18)
        XCTAssertEqual(ScriptureReferenceParser.parse("1 cor 13:4-7")?.book, "1 Corinthians")
    }

    func testZefaniaAndOSISImportWithoutShippingText() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let library = LibraryLayout(root: root)
        let zefania = """
        <XMLBIBLE biblename="Test Translation">
          <BIBLEBOOK bnumber="43" bname="John">
            <CHAPTER cnumber="3">
              <VERS vnumber="16">For God so loved the world.</VERS>
              <VERS vnumber="17">For God sent not his Son.</VERS>
            </CHAPTER>
          </BIBLEBOOK>
        </XMLBIBLE>
        """
        let imported = try BibleLibrary.importXML(data: Data(zefania.utf8), into: library)
        XCTAssertEqual(imported.verses.count, 2)
        let slides = BibleLibrary.slides(passage: ScripturePassage(book: "John", chapter: 3, startVerse: 16, endVerse: 17), bible: imported, linesPerSlide: 1)
        XCTAssertEqual(slides.count, 2)
        XCTAssertEqual(slides[0].itemType, .scripture)
        let osis = """
        <osis><osisText><div><verse osisID="John.3.16">For God so loved the world.</verse></div></osisText></osis>
        """
        let osisBible = try OSISImporter.parse(osis)
        XCTAssertEqual(osisBible.verses.first?.text, "For God so loved the world.")
        try? FileManager.default.removeItem(at: root)
    }

    func testPlanningBundleStripsChordsAndCachesOneFilePerSong() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let library = LibraryLayout(root: root, workspaceSlug: "sunday-services")
        let data = try Data(contentsOf: sampleBundleURL())
        let loaded = try PlanningBundle.load(data: data, linesPerSlide: 2, library: library)
        XCTAssertEqual(loaded.plan.organizationName, "Sample Congregation")
        XCTAssertFalse(loaded.plan.slides.contains { $0.lines.joined().contains("[") })
        XCTAssertTrue(loaded.plan.slides.contains { $0.itemType == .scripture && $0.reference == "John 1:1-5" })
        let songFiles = try FileManager.default.contentsOfDirectory(at: library.songsDirectory, includingPropertiesForKeys: nil)
        XCTAssertEqual(songFiles.filter { $0.pathExtension == "json" }.count, 1)
        let cached = try PlanningBundle.loadCached(library: library, linesPerSlide: 2)
        XCTAssertEqual(cached?.plan.slides.count, loaded.plan.slides.count)
        let state = PersistedLiveState(planID: loaded.plan.id, planTitle: loaded.plan.title, liveIndex: 3, previewIndex: 4, itemIndex: 0, cleared: ["slide"], announcement: "", overlay: "", message: "", maskEnabled: false, activePreset: "Audience", cleanShutdown: false)
        try AtomicFile.write(state, to: library.liveStateFile)
        let read = try JSONDecoder().decode(PersistedLiveState.self, from: Data(contentsOf: library.liveStateFile))
        XCTAssertEqual(read.liveIndex, 3)
        XCTAssertFalse(read.cleanShutdown)
        try? FileManager.default.removeItem(at: root)
    }

    private func sampleBundleURL() throws -> URL {
        let here = URL(fileURLWithPath: #filePath)
        let candidate = here.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/PresentationApp/Resources/sample-service.json")
        if FileManager.default.fileExists(atPath: candidate.path) { return candidate }
        throw CocoaError(.fileNoSuchFile)
    }
}

final class BuildTests: XCTestCase {
    func testBlankLineAndMarkerStartANewSlideAndRoundTrip() throws {
        let chart = """
        VERSE 1
        Amazing grace
        how sweet the sound

        That saved a wretch
        ---
        like me
        """
        let chunks = ChartParser.sectionChunks(from: chart)
        XCTAssertEqual(chunks.first?.chunks, [
            ["Amazing grace", "how sweet the sound"],
            ["That saved a wretch"],
            ["like me"],
        ])
        XCTAssertEqual(ChartParser.reflowChunks(chunks[0].chunks, perSlide: 4).count, 3)
        XCTAssertEqual(ChartParser.slideBreakMarks(in: chart).map(\.afterLine), [2, 3])
        let crlf = ["VERSE 1", "One", "", "Two"].joined(separator: "\u{000D}\u{000A}")
        XCTAssertEqual(ChartParser.sectionChunks(from: crlf).first?.chunks, [["One"], ["Two"]])
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let library = LibraryLayout(root: root, workspaceSlug: "sunday-services")
        try library.prepare()
        let song = EditableSong(id: "song-1", title: "Grace", arrangementID: "arr-1", chartText: chart, linesPerSlide: 4)
        try PlanEditor.saveSong(song, library: library)
        let saved = try JSONSerialization.jsonObject(with: Data(contentsOf: library.songsDirectory.appendingPathComponent("song-1.json"))) as? [String: Any]
        let arrangement = (saved?["arrangements"] as? [[String: Any]])?.first
        XCTAssertEqual(arrangement?["chart_text"] as? String, chart)
        let marks = arrangement?["slide_breaks"] as? [[String: Any]]
        XCTAssertEqual(marks?.compactMap { $0["after_line"] as? Int }, [2, 3])
        let flat = "VERSE 1\nOne\nTwo\nThree\nFour\n"
        let bundle: [String: Any] = [
            "organization": ["name": "Sample"],
            "songs": [[
                "id": "song-2",
                "title": "Flat",
                "arrangements": [[
                    "id": "arr-2",
                    "chart_text": flat,
                    "slide_breaks": [["section": "VERSE 1", "after_line": 2]],
                    "sections": [["id": "s1", "label": "VERSE 1"]],
                    "sequence": [["section_id": "s1"]],
                ]],
            ]],
            "plans": [[
                "id": "plan-2",
                "title": "Plan",
                "items": [["id": "11111111-1111-4111-8111-111111111111", "type": "song", "title": "Flat", "song_id": "song-2", "arrangement_id": "arr-2", "position": 1]],
            ]],
        ]
        let loaded = try PlanningBundle.load(data: try JSONSerialization.data(withJSONObject: bundle), linesPerSlide: 4, library: nil)
        XCTAssertEqual(loaded.plan.slides.map(\.lines), [["One", "Two"], ["Three", "Four"]])
        try? FileManager.default.removeItem(at: root)
    }

    func testSlideBreakOverrideIsKeptOnlyForTheSameChart() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let library = LibraryLayout(root: root, workspaceSlug: "youth")
        try library.prepare()
        let chart = "VERSE 1\n[G]Amazing grace\n"
        let override = SlideBreakOverride(arrangementID: "arr", chartHash: SlideBreaks.hash(chart: chart), linesPerSlide: 1)
        try SlideBreaks.save(override, library: library)
        XCTAssertEqual(SlideBreaks.load(arrangementID: "arr", chart: chart, library: library)?.linesPerSlide, 1)
        XCTAssertNil(SlideBreaks.load(arrangementID: "arr", chart: chart + "changed", library: library))
        try? FileManager.default.removeItem(at: root)
    }

    func testLiveItemChangesWaitAndOtherFilesDoNot() throws {
        let liveSong = FileManager.default.temporaryDirectory.appendingPathComponent("song-1.json")
        XCTAssertTrue(LiveChangeGate.affectsLiveItem(fileURL: liveSong, liveItemID: "item", liveSongID: "song-1"))
        let other = FileManager.default.temporaryDirectory.appendingPathComponent("song-2.json")
        XCTAssertFalse(LiveChangeGate.affectsLiveItem(fileURL: other, liveItemID: "item", liveSongID: "song-1"))
    }

    func testPlanningCenterItemsBecomeABundleAndSubsplashStaysStubbed() {
        let payload: [String: Any] = [
            "data": [[
                "id": "item-1",
                "attributes": ["title": "Amazing Grace", "item_type": "song"],
                "relationships": [
                    "song": ["data": ["id": "song-1"]],
                    "arrangement": ["data": ["id": "arr-1"]],
                ],
            ]],
        ]
        let included: [[String: Any]] = [[
            "type": "Arrangement",
            "id": "arr-1",
            "attributes": ["chord_chart": "VERSE 1\n[G]Amazing grace\n", "name": "Default"],
        ]]
        let bundle = PlanningCenterAPI.bundle(planTitle: "Sunday", itemsPayload: payload, included: included)
        let data = try! JSONSerialization.data(withJSONObject: bundle)
        let loaded = try! PlanningBundle.load(data: data, linesPerSlide: 2, library: nil)
        XCTAssertEqual(loaded.plan.slides.first?.lines.first, "Amazing grace")
        XCTAssertFalse(loaded.plan.slides.first?.lines.joined().contains("[") ?? true)
        XCTAssertTrue(SubsplashSource().describe().contains("not confirmed") || SubsplashSource().describe().contains("unavailable"))
    }

    func testPowerPointTextIsReadableWithoutPictures() {
        let xml = "<p:sp><a:t>Grace &amp; peace</a:t><a:t>Second line</a:t></p:sp>"
        XCTAssertEqual(SlideText.runs(in: xml), ["Grace & peace", "Second line"])
    }

    func testUnsafeIdsAndArchiveEntriesAreRejected() throws {
        XCTAssertNil(SafePath.storageID("../.ssh/id_rsa"))
        XCTAssertNil(SafePath.storageID("song/one"))
        XCTAssertEqual(SafePath.storageID("song-1"), "song-1")
        XCTAssertFalse(ZipSafety.isSafeEntry("../secret.txt"))
        XCTAssertFalse(ZipSafety.isSafeEntry("/etc/passwd"))
        XCTAssertTrue(ZipSafety.isSafeEntry("ppt/slides/slide1.xml"))
        let listing = """
          Length      Date    Time    Name
        ---------  ---------- -----   ----
             20  11-20-2026 12:00   ppt/slides/slide1.xml
             10  11-20-2026 12:00   ../outside.txt
        """
        let entries = ZipSafety.entries(fromListing: listing)
        XCTAssertEqual(entries.map(\.name), ["ppt/slides/slide1.xml", "../outside.txt"])
        XCTAssertFalse(entries.allSatisfy { ZipSafety.isSafeEntry($0.name) })
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let library = LibraryLayout(root: root, workspaceSlug: "../Documents")
        XCTAssertTrue(library.songsDirectory.path.contains("sunday-services"))
        XCTAssertFalse(library.songsDirectory.path.contains("Documents"))
        let escaped = """
        {"organization":{"name":"X"},"songs":[{"id":"../../escape","title":"Bad","arrangements":[{"id":"a","chart_text":"VERSE 1\\nLine"}]}],"plans":[{"id":"plan-1","title":"Plan","items":[]}]}
        """
        try library.prepare()
        _ = try PlanningBundle.load(data: Data(escaped.utf8), linesPerSlide: 2, library: library)
        let songs = try FileManager.default.contentsOfDirectory(at: library.songsDirectory, includingPropertiesForKeys: nil)
        XCTAssertTrue(songs.filter { $0.pathExtension == "json" }.isEmpty)
        let older = library.plansDirectory.appendingPathComponent("older.json")
        let newer = library.plansDirectory.appendingPathComponent("newer.json")
        try Data("{\"id\":\"older\",\"title\":\"Older\",\"items\":[]}".utf8).write(to: older)
        try Data("{\"id\":\"newer\",\"title\":\"Newer\",\"items\":[]}".utf8).write(to: newer)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-120)], ofItemAtPath: older.path)
        try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(30)], ofItemAtPath: newer.path)
        XCTAssertEqual(PlanningBundle.newestJSON(in: library.plansDirectory)?.lastPathComponent, "newer.json")
        let export = PlanningAppSource(baseURL: "http://planning.local/api").exportURL(updatedSince: nil)
        XCTAssertEqual(export?.path, "/api/v1/export")
        XCTAssertNil(PlanningAppSource(baseURL: "file:///etc/passwd").exportURL(updatedSince: nil))
        XCTAssertNil(SafePath.importFile("/etc/passwd"))
        try? FileManager.default.removeItem(at: root)
    }

    func testWorkspacesHaveSeparateFolders() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let sunday = LibraryLayout(root: root, workspaceSlug: "sunday-services")
        let youth = LibraryLayout(root: root, workspaceSlug: "youth")
        try sunday.prepare()
        try youth.prepare()
        XCTAssertNotEqual(sunday.songsDirectory.path, youth.songsDirectory.path)
        XCTAssertEqual(sunday.biblesDirectory.path, youth.biblesDirectory.path)
        try? FileManager.default.removeItem(at: root)
    }
}

final class PresetTests: XCTestCase {
    func testNamedPresetsMatchTheLayerStack() {
        let presets = PresetLibrary.builtIns()
        XCTAssertEqual(presets.map(\.name), ["Audience", "Lower third", "Full mix", "Lobby"])
        XCTAssertEqual(presets[1].visualLayers(), [.lowerThird])
        XCTAssertFalse(presets[0].layers.contains(.lowerThird))
        XCTAssertEqual(LayerKind.stackOrder, [.screenColor, .background, .liveInput, .slide, .announcements, .overlay, .lowerThird, .messages, .mask])
        XCTAssertFalse(LayerKind.audio.isVisual)
    }
}

final class ControlRouterTests: XCTestCase {
    func testNextAndClearRoutes() {
        let fake = FakeControl()
        let router = ControlRouter()
        router.control = fake
        let next = router.handle(method: "POST", path: "/v1/next", body: Data())
        XCTAssertEqual(next.status, 200)
        XCTAssertEqual(fake.nextCount, 1)
        let clear = router.handle(method: "POST", path: "/v1/layers/lowerThird/clear", body: Data())
        XCTAssertEqual(clear.status, 200)
        XCTAssertEqual(fake.cleared, ["lowerThird"])
        let missing = router.handle(method: "GET", path: "/v1/missing", body: Data())
        XCTAssertEqual(missing.status, 404)
        let unavailable = router.handle(method: "POST", path: "/v1/build/lyric-rules", body: Data("{}".utf8))
        XCTAssertEqual(unavailable.status, 400)
        XCTAssertEqual((unavailable.json as? [String: Any])?["error"] as? String, "not available in this build yet")
    }

    func testItemStepAndSectionRoutes() {
        let fake = FakeControl()
        let router = ControlRouter()
        router.control = fake
        XCTAssertEqual(router.handle(method: "POST", path: "/v1/items/next", body: Data()).status, 200)
        XCTAssertEqual(router.handle(method: "POST", path: "/v1/items/previous", body: Data()).status, 409)
        XCTAssertEqual(fake.steps, [1, -1])
        XCTAssertEqual(router.handle(method: "POST", path: "/v1/go/section", body: Data(#"{"section":" Chorus "}"#.utf8)).status, 200)
        XCTAssertEqual(router.handle(method: "POST", path: "/v1/go/section", body: Data(#"{"name":"Bridge"}"#.utf8)).status, 404)
        XCTAssertEqual(router.handle(method: "POST", path: "/v1/go/section", body: Data(#"{"section":"  "}"#.utf8)).status, 400)
        XCTAssertEqual(fake.sections, ["Chorus", "Bridge"])
    }

    func testNewOutputSizesAreCleaned() {
        let fake = FakeControl()
        let router = ControlRouter()
        router.control = fake
        _ = router.handle(method: "POST", path: "/v1/outputs", body: Data(#"{"width":0,"height":99999}"#.utf8))
        XCTAssertEqual(fake.addedOutput["width"] as? Int, 1920)
        XCTAssertEqual(fake.addedOutput["height"] as? Int, 7680)
    }

    func testNewOutputFieldsAreCleaned() {
        let fake = FakeControl()
        let router = ControlRouter()
        router.control = fake
        _ = router.handle(method: "POST", path: "/v1/outputs", body: Data(#"{"name":"  ","kind":" HX ","ndiGroups":" a, b ,a,","numerator":30000,"denominator":1001}"#.utf8))
        XCTAssertEqual(fake.addedOutput["name"] as? String, "Output")
        XCTAssertEqual(fake.addedOutput["kind"] as? String, "ndiHX3")
        XCTAssertEqual(fake.addedOutput["ndiGroups"] as? String, "a,b")
        XCTAssertEqual(fake.addedOutput["numerator"] as? Int, 30000)
        let rejected = FakeControl()
        router.control = rejected
        _ = router.handle(method: "POST", path: "/v1/outputs", body: Data(#"{"numerator":30,"denominator":7}"#.utf8))
        XCTAssertTrue(rejected.addedOutput.isEmpty)
    }

    func testUntilTimersAndItemTypesAreCleaned() {
        let fake = FakeControl()
        let router = ControlRouter()
        router.control = fake
        _ = router.handle(method: "POST", path: "/v1/timers", body: Data(#"{"name":"Doors","mode":"until","until":"tomorrow"}"#.utf8))
        XCTAssertTrue(fake.startedTimer.isEmpty)
        _ = router.handle(method: "POST", path: "/v1/timers", body: Data(#"{"name":"Doors","mode":"until","until":"2026-12-01T05:59:00.000Z"}"#.utf8))
        XCTAssertEqual(fake.startedTimer["until"] as? String, "2026-12-01T05:59:00Z")
        _ = router.handle(method: "POST", path: "/v1/build/items", body: Data(#"{"title":"Welcome","type":" SONG "}"#.utf8))
        _ = router.handle(method: "POST", path: "/v1/build/items", body: Data(#"{"title":"Welcome","type":"banana"}"#.utf8))
        XCTAssertEqual(fake.addedItems, ["song", "announcement"])
    }

    func testLogoAndMediaRoutes() {
        let fake = FakeControl()
        let router = ControlRouter()
        router.control = fake
        _ = router.handle(method: "POST", path: "/v1/logo", body: Data("{}".utf8))
        _ = router.handle(method: "POST", path: "/v1/logo", body: Data(#"{"enabled":false}"#.utf8))
        _ = router.handle(method: "POST", path: "/v1/logo", body: Data(#"{"enabled":"yes"}"#.utf8))
        XCTAssertEqual(fake.logoSettings.count, 3)
        XCTAssertNil(fake.logoSettings[0])
        XCTAssertEqual(fake.logoSettings[1], Optional(false))
        XCTAssertEqual(fake.logoSettings[2], Optional(true))

        let media = router.handle(method: "GET", path: "/v1/media", body: Data())
        let listed = (media.json as? [String: Any])?["media"] as? [[String: Any]]
        XCTAssertEqual(media.status, 200)
        XCTAssertEqual(listed?.first?["id"] as? String, "still")

        let slide = router.handle(method: "POST", path: "/v1/media/still/background", body: Data(#"{"scope":"slide"}"#.utf8))
        XCTAssertEqual(slide.status, 200)
        let item = router.handle(method: "POST", path: "/v1/media/Sky%20One/background", body: Data())
        XCTAssertEqual(item.status, 200)
        XCTAssertEqual(fake.backgrounds.map(\.0), ["still", "Sky One"])
        XCTAssertEqual(fake.backgrounds.map(\.1), ["slide", "item"])

        let bad = router.handle(method: "POST", path: "/v1/media/still/background", body: Data(#"{"target":"both"}"#.utf8))
        XCTAssertEqual(bad.status, 400)
        XCTAssertEqual(fake.backgrounds.count, 2)
    }
}

final class MultitrackTests: XCTestCase {
    func testQueuedJumpLandsOnTheBoundary() {
        var session = makeSession(bpm: nil)
        session.playing = true
        session.sample = 48_000 - 100
        session.queue(sectionID: "chorus", immediate: false)
        XCTAssertEqual(session.queuedSectionName, "Chorus")
        _ = session.render(frames: MultitrackSession.bufferFrames)
        XCTAssertEqual(session.currentSectionName, "Chorus")
        XCTAssertNil(session.queuedSectionID)
        XCTAssertLessThanOrEqual(abs(session.sample - 96_000), Int64(MultitrackSession.bufferFrames))
        XCTAssertLessThanOrEqual(abs(session.lastJumpError), Int64(MultitrackSession.bufferFrames))
    }

    func testQueuedJumpUsesTheNextBarWhenThereIsATempo() {
        var session = makeSession(bpm: 120)
        session.playing = true
        session.sample = 1_000
        session.queue(sectionID: "chorus", immediate: false)
        let bar = session.barLength!
        XCTAssertEqual(bar, 96_000)
        var guardLoops = 0
        while session.queuedSectionID != nil && guardLoops < 1_000 {
            _ = session.render(frames: MultitrackSession.bufferFrames)
            guardLoops += 1
        }
        XCTAssertEqual(session.currentSectionName, "Chorus")
        XCTAssertLessThanOrEqual(abs(session.sample - 96_000), Int64(MultitrackSession.bufferFrames))
        XCTAssertLessThanOrEqual(abs(session.lastJumpError), Int64(MultitrackSession.bufferFrames))
    }

    func testImmediateJumpDoesNotWait() {
        var session = makeSession(bpm: 120)
        session.playing = true
        session.sample = 1_000
        session.immediateJumps = true
        session.queue(sectionID: "verse", immediate: true)
        XCTAssertEqual(session.sample, 48_000)
        XCTAssertEqual(session.currentSectionName, "Verse 1")
        XCTAssertNil(session.queuedSectionID)
    }

    func testNoDriftAcrossTenMinutes() {
        var session = makeSession(bpm: 120)
        session.playing = true
        let total = 10 * 60 * Int(session.sampleRate)
        var rendered = 0
        while rendered < total {
            _ = session.render(frames: MultitrackSession.bufferFrames)
            rendered += MultitrackSession.bufferFrames
        }
        let positions = session.tracks.map(\.readPosition)
        XCTAssertEqual(Set(positions).count, 1)
        XCTAssertEqual(positions[0], session.sample)
        XCTAssertGreaterThanOrEqual(session.sample, Int64(total))
    }

    func testLoopRepeatsTheCurrentSection() {
        var session = makeSession(bpm: nil)
        session.playing = true
        session.loopSection = true
        session.sample = 48_000 - 10
        _ = session.render(frames: MultitrackSession.bufferFrames)
        XCTAssertLessThan(session.sample, 48_000)
        XCTAssertEqual(session.currentSectionName, "Intro")
    }

    func testDemoServiceKeepsMediaWhenLinesChange() {
        let plan = ServiceDemo.make(imagePath: "/tmp/still.png", videoPath: "/tmp/clip.mp4", linesPerSlide: 2)
        XCTAssertEqual(plan.id, ServiceDemo.id)
        XCTAssertTrue(plan.slides.contains { $0.itemType == .song })
        XCTAssertTrue(plan.slides.contains { $0.itemType == .scripture })
        XCTAssertTrue(plan.slides.contains { $0.itemType == .media && $0.imagePath == "/tmp/still.png" })
        XCTAssertTrue(plan.slides.contains { $0.itemType == .media && MediaKind.isVideo($0.imagePath ?? "") })
        XCTAssertTrue(plan.slides.contains { $0.itemType == .announcement })
        let items = Set(plan.slides.map(\.itemIndex))
        XCTAssertGreaterThanOrEqual(items.count, 5)
        let reflowed = PlanReflow.apply(plan.slides, perSlide: 1)
        XCTAssertEqual(reflowed.filter { $0.imagePath != nil }.count, 2)
        XCTAssertTrue(reflowed.contains { $0.itemType == .announcement && $0.lines.count == 2 })
    }

    func testArrangementSectionsImportWhenPresent() {
        let arrangement: [String: Any] = [
            "sections": [
                ["id": "a", "label": "Intro"],
                ["id": "b", "label": "Verse 1", "start_seconds": 8],
            ],
        ]
        let sections = MultitrackSession.importSections(from: arrangement, sampleRate: 48_000, length: 48_000 * 32)
        XCTAssertEqual(sections.map(\.name), ["Intro", "Verse 1"])
        XCTAssertEqual(sections[1].startSample, 384_000)
    }

    private func makeSession(bpm: Double?) -> MultitrackSession {
        var session = MultitrackSession(sampleRate: 48_000, bpm: bpm, beatsPerBar: 4, length: 48_000 * 32)
        session.sections = [
            .init(id: "intro", name: "Intro", startSample: 0),
            .init(id: "verse", name: "Verse 1", startSample: 48_000),
            .init(id: "chorus", name: "Chorus", startSample: 96_000),
        ]
        session.tracks = [
            .init(id: "click", name: "Click", role: "click", outputPair: 0, pcm: [Float](repeating: 0.2, count: 1_000)),
            .init(id: "guide", name: "Guide", role: "guide", outputPair: 0, pcm: [Float](repeating: 0.1, count: 1_000)),
            .init(id: "stem", name: "Pad", role: "stem", outputPair: 1, pcm: [Float](repeating: 0.3, count: 1_000)),
        ]
        return session
    }
}

private final class FakeControl: ShowControl {
    var nextCount = 0
    var cleared: [String] = []
    var steps: [Int] = []
    var sections: [String] = []
    var addedOutput: [String: Any] = [:]
    var startedTimer: [String: Any] = [:]
    var addedItems: [String] = []
    func apiStepItem(_ step: Int) -> Bool { steps.append(step); return step > 0 }
    func apiGoToSection(_ name: String) -> Bool { sections.append(name); return name == "Chorus" }
    func apiStatus() -> [String: Any] { [:] }
    func apiLive() -> [String: Any] { ["liveIndex": 1] }
    func apiNext() { nextCount += 1 }
    func apiPrevious() {}
    func apiGo(slide: Int) {}
    func apiClearLayer(_ name: String) { cleared.append(name) }
    func apiClearAll() {}
    func apiOutputs() -> [[String: Any]] { [] }
    func apiAddOutput(_ body: [String: Any]) throws -> [String: Any] { addedOutput = body; return [:] }
    func apiStartTimer(_ body: [String: Any]) { startedTimer = body }
    func apiAddItem(title: String, type: String) { addedItems.append(type) }
    func apiRemoveOutput(_ id: UUID) {}
    func apiApplyPreset(output: UUID, name: String) throws {}
    func apiPresets() -> [[String: Any]] { [] }
    func apiSetTransition(layer: String, kind: String, duration: Double) {}
    func apiSources() -> [[String: Any]] { [] }
    func apiSetLiveInput(_ body: [String: Any]) throws {}
    func apiAudioPlay(fadeIn: Double, bed: Bool) {}
    func apiAudioStop(fadeOut: Double) {}
    func apiAudioDevices() -> [[String: Any]] { [] }
    func apiSetAudioDevice(_ id: UInt32) {}
    func apiSetText(layer: String, text: String) {}
    func apiSetMask(enabled: Bool, inset: Double) {}
    func apiSetColor(layer: String, color: RGBAColor) {}
    func apiFireCue(_ id: String) throws {}
    func apiPlugins() -> [[String: Any]] { [] }
    func apiShutdown() {}
    var logoSettings: [Bool?] = []
    var backgrounds: [(String, String)] = []
    func apiSetLogo(enabled: Bool?) { logoSettings.append(enabled) }
    func apiMedia() -> [[String: Any]] { [["id": "still", "name": "Still", "kind": "image"]] }
    func apiSetBackground(id: String, scope: String) throws -> [String: Any] {
        backgrounds.append((id, scope))
        return ["ok": true]
    }
}
