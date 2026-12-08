import XCTest
@testable import PresentationCore

final class MacroTests: XCTestCase {
    private func slide(_ type: ItemType = .song, _ n: Int) -> PlanSlide {
        PlanSlide(id: StableID.uuid("slide-\(type.rawValue)-\(n)"), itemID: UUID(), itemTitle: "Item", itemType: type, sectionLabel: "Verse 1", lines: ["line \(n)"], reference: nil)
    }

    private var catalog: SongCatalog {
        var c = SongCatalog.empty()
        c.macros = [Macro(id: "m-look", name: "Scripture look", actions: ["bin:color:black", "logo:hide"])]
        return c
    }

    func testAddAndRemoveAMacroOnSeveralSlidesAtOnce() {
        let slides = (0..<4).map { slide(.song, $0) }
        var c = SlideMacros.adding("builtin-clear-lower-third", to: Array(slides[0...2]), in: catalog)
        XCTAssertEqual(slides.map { SlideMacros.effective($0, in: c) }, [["builtin-clear-lower-third"], ["builtin-clear-lower-third"], ["builtin-clear-lower-third"], []])
        c = SlideMacros.adding("m-look", to: [slides[1]], in: c)
        XCTAssertEqual(SlideMacros.effective(slides[1], in: c), ["builtin-clear-lower-third", "m-look"])
        c = SlideMacros.adding("m-look", to: [slides[1]], in: c)
        XCTAssertEqual(SlideMacros.effective(slides[1], in: c).count, 2, "adding twice does not duplicate")
        XCTAssertEqual(SlideMacros.union(Array(slides[0...2]), in: c), ["builtin-clear-lower-third", "m-look"])
        c = SlideMacros.removing("builtin-clear-lower-third", from: Array(slides[0...2]), in: c)
        XCTAssertEqual(slides.map { SlideMacros.effective($0, in: c) }, [[], ["m-look"], [], []])
    }

    func testTemplateMacroAppliesToEveryScriptureSlideIncludingNewOnes() {
        var c = SlideMacros.settingTemplate(.scripture, macroIDs: ["m-look"], in: catalog)
        let verse = slide(.scripture, 1)
        let added = PlanSlide(id: UUID(), itemID: UUID(), itemTitle: "John 3:16", itemType: .scripture, sectionLabel: "John 3:16", lines: ["For God so loved"], reference: "John 3:16")
        XCTAssertEqual(SlideMacros.effective(verse, in: c), ["m-look"])
        XCTAssertEqual(SlideMacros.effective(added, in: c), ["m-look"], "scripture added later gets the template macro")
        XCTAssertEqual(SlideMacros.effective(slide(.song, 1), in: c), [], "songs are not scripture")
        XCTAssertEqual(SlideMacros.actions(for: added, in: c), ["bin:color:black", "logo:hide"])
        c = SlideMacros.removing("m-look", from: [verse], in: c)
        XCTAssertEqual(SlideMacros.effective(verse, in: c), [], "one slide can drop its template macro")
        XCTAssertEqual(SlideMacros.effective(added, in: c), ["m-look"])
        c = SlideMacros.resetting([verse], in: c)
        XCTAssertEqual(SlideMacros.effective(verse, in: c), ["m-look"])
        c = SlideMacros.settingTemplate(.scripture, macroIDs: [], in: c)
        XCTAssertNil(c.templateMacros)
    }

    func testMacrosSaveDeleteAndSurviveSaving() throws {
        var c = try XCTUnwrap(MacroLibrary.saving(Macro(id: "m2", name: "  Walk in ", actions: ["logo:show"]), in: catalog))
        XCTAssertEqual(MacroLibrary.macro("m2", in: c)?.name, "Walk in")
        XCTAssertNil(MacroLibrary.saving(Macro(id: "m3", name: " ", actions: []), in: c))
        XCTAssertNil(MacroLibrary.saving(Macro(id: "builtin-blackout", name: "x", actions: []), in: c), "built-ins are read-only")
        c = SlideMacros.adding("m2", to: [slide(.song, 1)], in: c)
        c = SlideMacros.settingTemplate(.scripture, macroIDs: ["m2", "m-look"], in: c)
        let data = try JSONEncoder().encode(c)
        let back = try JSONDecoder().decode(SongCatalog.self, from: data)
        XCTAssertEqual(back, c)
        c = MacroLibrary.deleting("m2", in: back)
        XCTAssertNil(MacroLibrary.macro("m2", in: c))
        XCTAssertEqual(SlideMacros.effective(slide(.song, 1), in: c), [])
        XCTAssertEqual(c.templateMacros?["scripture"], ["m-look"])
    }

    func testOldCatalogsWithoutMacrosStillOpen() throws {
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(SongCatalog.empty())) as! [String: Any]
        json.removeValue(forKey: "macros")
        let decoded = try JSONDecoder().decode(SongCatalog.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(decoded.slideMacros)
        XCTAssertEqual(MacroLibrary.all(decoded).count, CueLibrary.all.count)
    }

    func testCommandAndShiftClickSelectSeveralSlides() {
        var s = SlideSelection()
        let visible = [4, 5, 6, 7, 8]
        XCTAssertTrue(s.click(5, command: false, shift: false, visible: visible), "plain click goes live")
        XCTAssertFalse(s.click(7, command: false, shift: true, visible: visible), "shift-click selects without going live")
        XCTAssertEqual(s.selected, [5, 6, 7])
        XCTAssertFalse(s.click(6, command: true, shift: false, visible: visible))
        XCTAssertEqual(s.selected, [5, 7])
        XCTAssertFalse(s.click(8, command: true, shift: false, visible: visible))
        XCTAssertEqual(s.selected, [5, 7, 8])
        XCTAssertEqual(s.target(forRightClickOn: 7), [5, 7, 8], "right-click inside the selection acts on all of it")
        XCTAssertEqual(s.target(forRightClickOn: 4), [4])
    }
}
