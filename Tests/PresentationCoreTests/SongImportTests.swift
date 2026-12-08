import XCTest
@testable import PresentationCore

final class SongImportTests: XCTestCase {
    func testPunctuationIsRemovedButApostrophesAndHyphensInWordsStay() {
        XCTAssertEqual(LyricPunctuation.strip("Amazing grace, how sweet the sound!"), "Amazing grace how sweet the sound")
        XCTAssertEqual(LyricPunctuation.strip("I'm found; was blind. Now I see…"), "I'm found was blind Now I see")
        XCTAssertEqual(LyricPunctuation.strip("\"Holy, holy\" – God's ever-faithful"), "Holy holy God's ever-faithful")
        XCTAssertEqual(LyricPunctuation.strip("Who is like You?"), "Who is like You")
    }

    func testPlainTextStanzasBecomeSlidesWithGroups() throws {
        let text = "Verse 1\nAmazing grace, how sweet\nThat saved a wretch.\n\nI once was lost\nBut now am found\n\nChorus\nMy chains are gone\nI've been set free!\n"
        let song = try SongFileImport.importText(text, title: "Amazing Grace")
        XCTAssertEqual(song.slideCount, 3)
        XCTAssertEqual(song.lyrics, "[Verse 1]\nAmazing grace how sweet\nThat saved a wretch\n\nI once was lost\nBut now am found\n\n[Chorus]\nMy chains are gone\nI've been set free")
    }

    func testSongSelectTextKeepsTitleAuthorAndCCLI() throws {
        let text = "Great Is Thy Faithfulness\n\nVerse 1\nGreat is Thy faithfulness, O God my Father\n\nCCLI Song # 18723\nThomas Chisholm | William Runyan\n© 1923 Hope Publishing\nFor use solely with the SongSelect® Terms of Use.\n"
        let song = try SongFileImport.importText(text, title: "file")
        XCTAssertEqual(song.title, "Great Is Thy Faithfulness")
        XCTAssertEqual(song.ccli, "18723")
        XCTAssertEqual(song.author, "Thomas Chisholm | William Runyan")
        XCTAssertEqual(song.lyrics, "[Verse 1]\nGreat is Thy faithfulness O God my Father")
    }

    func testChordProDropsChordsAndUsesSections() throws {
        let text = "{title: Holy Ground}\n{artist: Someone}\n{start_of_verse}\n[G]We are standing, on [C]holy ground\n{end_of_verse}\n\n{start_of_chorus}\nFor the [D]Lord is present\n{end_of_chorus}\n"
        let song = try SongFileImport.importText(text, title: "x")
        XCTAssertEqual(song.title, "Holy Ground")
        XCTAssertEqual(song.lyrics, "[Verse 1]\nWe are standing on holy ground\n\n[Chorus]\nFor the Lord is present")
    }

    func testOpenLyricsFollowsVerseOrder() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <song xmlns="http://openlyrics.info/namespace/2009/song"><properties><titles><title>Be Thou My Vision</title></titles>
        <verseOrder>v1 c1 v1</verseOrder><authors><author>Trad.</author></authors></properties>
        <lyrics><verse name="v1"><lines>Be Thou my vision,<br/>O Lord of my heart.</lines></verse>
        <verse name="c1"><lines>Naught be all else to me</lines></verse></lyrics></song>
        """
        let doc = try XCTUnwrap(SongReaders.read(Data(xml.utf8), fileName: "vision.xml"))
        let song = try SongFileImport.song(from: doc, file: "vision.xml")
        XCTAssertEqual(song.title, "Be Thou My Vision")
        XCTAssertEqual(song.lyrics, "[Verse 1]\nBe Thou my vision\nO Lord of my heart\n\n[Chorus 1]\nNaught be all else to me\n\n[Verse 1]\nBe Thou my vision\nO Lord of my heart")
    }

    func testProPresenter6SlidesComeFromTheirRTF() throws {
        let rtf = Data("{\\rtf1\\ansi{\\fonttbl\\f0 Helvetica;}\\f0 Holy, holy, holy\\line Lord God Almighty}".utf8).base64EncodedString()
        let xml = """
        <RVPresentationDocument CCLIAuthor="Reginald Heber" CCLISongNumber="1156"><groups>
        <RVSlideGrouping name="Verse 1" uuid="g1"><slides><RVDisplaySlide label=""><displayElements><RVTextElement>
        <NSString rvXMLIvarName="RTFData">\(rtf)</NSString></RVTextElement></displayElements></RVDisplaySlide></slides></RVSlideGrouping>
        </groups></RVPresentationDocument>
        """
        let doc = try XCTUnwrap(SongReaders.read(Data(xml.utf8), fileName: "Holy.pro6"))
        let song = try SongFileImport.song(from: doc, file: "Holy.pro6")
        XCTAssertEqual(song.author, "Reginald Heber")
        XCTAssertEqual(song.ccli, "1156")
        XCTAssertEqual(song.slideCount, 1)
        XCTAssertTrue(song.lyrics.hasPrefix("[Verse 1]\nHoly holy holy"), song.lyrics)
    }

    func testProPresenter7GroupsAndArrangementOrder() throws {
        func field(_ n: Int, _ bytes: [UInt8]) -> [UInt8] { varint(UInt64(n << 3 | 2)) + varint(UInt64(bytes.count)) + bytes }
        func varint(_ v: UInt64) -> [UInt8] { var v = v; var out: [UInt8] = []; repeat { var b = UInt8(v & 0x7f); v >>= 7; if v > 0 { b |= 0x80 }; out.append(b) } while v > 0; return out }
        func str(_ s: String) -> [UInt8] { Array(s.utf8) }
        func cue(_ id: String, _ words: String) -> [UInt8] {
            let rtf = str("{\\rtf1\\ansi \(words)}")
            let text = field(5, rtf)
            let graphics = field(13, text)
            let element = field(1, graphics)
            let base = field(1, element)
            let presentationSlide = field(1, base)
            let slideAction = field(2, presentationSlide)
            let action = field(23, slideAction)
            return field(1, field(1, str(id))) + field(10, action)
        }
        func group(_ id: String, _ name: String, _ cues: [String]) -> [UInt8] {
            field(1, field(1, field(1, str(id))) + field(2, str(name))) + cues.flatMap { field(2, field(1, str($0))) }
        }
        var file: [UInt8] = field(3, str("Song"))
        file += field(13, cue("c1", "First line, here."))
        file += field(13, cue("c2", "Chorus words!"))
        file += field(12, group("g1", "Verse 1", ["c1"]))
        file += field(12, group("g2", "Chorus", ["c2"]))
        file += field(11, field(1, field(1, str("a1"))) + field(2, str("Full")) + field(3, field(1, str("g2"))) + field(3, field(1, str("g1"))) + field(3, field(1, str("g2"))))
        let doc = try XCTUnwrap(SongReaders.read(Data(file), fileName: "Song.pro"))
        let song = try SongFileImport.song(from: doc, file: "Song.pro")
        XCTAssertEqual(song.lyrics, "[Chorus]\nChorus words\n\n[Verse 1]\nFirst line here\n\n[Chorus]\nChorus words")
    }

    func testUnnamedGroupsGetSectionNamesFromRepeatsOrLabels() {
        let inferred = SongSections.infer([(nil, ["a"]), (nil, ["b"]), (nil, ["C"]), (nil, ["d"]), (nil, ["C"])])
        XCTAssertEqual(inferred.map(\.name), ["Verse 1", "Chorus", "Verse 2", "Chorus"])
        XCTAssertEqual(inferred.first?.slides, [["a"], ["b"]])
        let labelled = SongSections.infer([("Verse 1", ["a"]), (nil, ["b"]), ("Bridge", ["c"])])
        XCTAssertEqual(labelled.map(\.name), ["Verse 1", "Bridge"])
    }

    func testReflowKeepsWrittenBreaksAndLabelsAndRoundTrips() {
        let text = "[Verse 1]\nOne\nTwo\nThree\n\nFour\n---\nFive\n\n[Chorus]\nSix"
        let slides = Reflow.slides(text)
        XCTAssertEqual(slides.map(\.lines), [["One", "Two", "Three"], ["Four"], ["Five"], ["Six"]])
        XCTAssertEqual(slides.map(\.section), ["Verse 1", "Verse 1", "Verse 1", "Chorus"])
        XCTAssertEqual(Reflow.slides(Reflow.text(from: slides)), slides)
    }

    func testImportedSongsUseReflowBreaksInTheService() {
        let song = CatalogSong(id: "s", title: "T", author: "", lyrics: "[Verse 1]\nA\nB\nC\nD", lyricRules: Reflow.rulesText)
        XCTAssertTrue(song.usesReflow)
        XCTAssertEqual(song.slides().count, 1, "a 4-line Reflow slide is not re-split at two lines")
        let typed = CatalogSong(id: "t", title: "T", author: "", lyrics: "Verse 1\nA, b.\nC\nD")
        XCTAssertEqual(typed.slides().first?.lines.first, "A, b.", "typed lyrics keep the punctuation that was typed")
    }

    func testScriptureAndSermonCodeNeverStripsPunctuation() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let core = root.appendingPathComponent("Sources/PresentationCore")
        for name in try FileManager.default.contentsOfDirectory(atPath: core.path) where name.lowercased().contains("scripture") || name.lowercased().contains("bible") || name.lowercased().contains("sermon") {
            let text = try String(contentsOf: core.appendingPathComponent(name), encoding: .utf8)
            XCTAssertFalse(text.contains("LyricPunctuation"), name)
        }
    }

    /// Run with PA_PRO_LIBRARY=<folder of .pro files> to check real ProPresenter files.
    func testRealProPresenterLibraryIfPresent() throws {
        guard let folder = ProcessInfo.processInfo.environment["PA_PRO_LIBRARY"] else { throw XCTSkip("PA_PRO_LIBRARY not set") }
        let urls = (FileManager.default.enumerator(atPath: folder)?.allObjects as? [String] ?? []).filter { $0.hasSuffix(".pro") }.prefix(300)
        var ok = 0
        var named = 0
        var failed: [String] = []
        for path in urls {
            let url = URL(fileURLWithPath: folder).appendingPathComponent(path)
            if let song = try? SongFileImport.importFile(url), song.slideCount > 0 {
                ok += 1
                if song.lyrics.contains("[Verse 1]") || song.lyrics.contains("[Chorus") { named += 1 }
                if song.lyrics.contains("[Group ") { failed.append("generic group name: " + path) }
                if path.hasSuffix("Yeshua.pro") { print("SAMPLE \(song.title): \(song.lyrics.prefix(240).replacingOccurrences(of: "\n", with: " | "))") }
            } else { failed.append(path) }
        }
        print("PRO7 import: \(ok) of \(urls.count) read, \(named) with Verse 1/Chorus groups; failed: \(failed.prefix(10))")
        XCTAssertGreaterThan(Double(ok), Double(urls.count) * 0.8)
    }
}
