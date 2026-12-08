import Foundation
import PresentationCore

extension Engine {
    var allMacros: [Macro] { MacroLibrary.all(catalog) }

    /// Runs the live slide's macros (its own, or its template's). Called when a slide goes live.
    func fireLiveSlideMacros() {
        guard plan.slides.indices.contains(liveIndex) else { return }
        let actions = SlideMacros.actions(for: plan.slides[liveIndex], in: catalog)
        guard !actions.isEmpty else { return }
        for action in actions { run(macroAction: action) }
        log.write("macros fired on slide \(liveIndex + 1): \(actions.joined(separator: ", "))")
    }

    func run(macroAction action: String) {
        if action.hasPrefix("cue:") {
            try? apiFireCue(String(action.dropFirst(4)))
        } else if action.hasPrefix("bin:") {
            chooseMediaBinTile(String(action.dropFirst(4)))
        } else if action == "logo:show" || action == "logo:hide" {
            if showingLogo != (action == "logo:show") { toggleLogo() }
        }
    }

    func addMacro(_ macroID: String, toSlides indexes: [Int]) {
        let slides = indexes.filter { plan.slides.indices.contains($0) }.map { plan.slides[$0] }
        guard !slides.isEmpty else { return }
        saveMacroCatalog(SlideMacros.adding(macroID, to: slides, in: catalog),
                         status: "Added \(MacroLibrary.names([macroID], in: catalog).first ?? "macro") to \(slides.count) slide\(slides.count == 1 ? "" : "s").")
    }

    func removeMacro(_ macroID: String, fromSlides indexes: [Int]) {
        let slides = indexes.filter { plan.slides.indices.contains($0) }.map { plan.slides[$0] }
        guard !slides.isEmpty else { return }
        saveMacroCatalog(SlideMacros.removing(macroID, from: slides, in: catalog),
                         status: "Removed \(MacroLibrary.names([macroID], in: catalog).first ?? "macro") from \(slides.count) slide\(slides.count == 1 ? "" : "s").")
    }

    func resetMacros(slides indexes: [Int]) {
        let slides = indexes.filter { plan.slides.indices.contains($0) }.map { plan.slides[$0] }
        saveMacroCatalog(SlideMacros.resetting(slides, in: catalog), status: "Slides use their template's macros again.")
    }

    func macroIDs(onSlides indexes: [Int]) -> [String] {
        SlideMacros.union(indexes.filter { plan.slides.indices.contains($0) }.map { plan.slides[$0] }, in: catalog)
    }

    func setTemplateMacros(_ type: ItemType, _ ids: [String]) {
        saveMacroCatalog(SlideMacros.settingTemplate(type, macroIDs: ids, in: catalog), status: "\(type.rawValue.capitalized) template macros saved.")
    }

    func saveMacro(_ macro: Macro) {
        guard let next = MacroLibrary.saving(macro, in: catalog) else {
            statusLine = "Give the macro a name."
            return
        }
        saveMacroCatalog(next, status: "Macro \(macro.name) saved.")
    }

    func deleteMacro(_ id: String) {
        saveMacroCatalog(MacroLibrary.deleting(id, in: catalog), status: "Macro deleted.")
    }

    private func saveMacroCatalog(_ next: SongCatalog, status: String) {
        catalog = next
        do { try SongCatalogStore.save(catalog); statusLine = status } catch { statusLine = error.localizedDescription }
        objectWillChange.send()
    }
}
