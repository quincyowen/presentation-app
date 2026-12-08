import Foundation

/// A named list of actions fired when a slide goes live, like a ProPresenter macro.
/// Actions are strings so they save simply: "cue:<cue id>", "bin:<Media Bin tile id>", "logo:show", "logo:hide".
public struct Macro: Codable, Equatable, Identifiable {
    public var id: String
    public var name: String
    public var actions: [String]

    public init(id: String, name: String, actions: [String]) {
        self.id = id
        self.name = name
        self.actions = actions
    }
}

public enum MacroLibrary {
    /// One built-in macro per cue, then the operator's own.
    public static func all(_ catalog: SongCatalog) -> [Macro] {
        CueLibrary.all.map { Macro(id: "builtin-\($0.id)", name: $0.name, actions: ["cue:\($0.id)"]) } + (catalog.macros ?? [])
    }

    public static func macro(_ id: String, in catalog: SongCatalog) -> Macro? {
        all(catalog).first { $0.id == id }
    }

    public static func names(_ ids: [String], in catalog: SongCatalog) -> [String] {
        let known = all(catalog)
        return ids.compactMap { id in known.first { $0.id == id }?.name }
    }

    /// Adds or replaces an operator macro. Returns nil for an empty name.
    public static func saving(_ macro: Macro, in catalog: SongCatalog) -> SongCatalog? {
        let name = macro.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !macro.id.hasPrefix("builtin-") else { return nil }
        var next = catalog
        var list = next.macros ?? []
        var clean = macro
        clean.name = String(name.prefix(60))
        if let index = list.firstIndex(where: { $0.id == macro.id }) { list[index] = clean } else { list.append(clean) }
        next.macros = list
        return next
    }

    /// Deletes an operator macro and takes it off every slide and template.
    public static func deleting(_ id: String, in catalog: SongCatalog) -> SongCatalog {
        var next = catalog
        next.macros = (next.macros ?? []).filter { $0.id != id }
        next.slideMacros = next.slideMacros?.mapValues { $0.filter { $0 != id } }
        next.templateMacros = next.templateMacros?.mapValues { $0.filter { $0 != id } }
        return next
    }
}

public enum SlideMacros {
    /// The macros a slide fires: its own list once edited, else its template's.
    public static func effective(_ slide: PlanSlide, in catalog: SongCatalog) -> [String] {
        if let own = catalog.slideMacros?[slide.id.uuidString] { return own }
        return catalog.templateMacros?[slide.itemType.rawValue] ?? []
    }

    /// Adds one macro to every selected slide, keeping what each already fires.
    public static func adding(_ macroID: String, to slides: [PlanSlide], in catalog: SongCatalog) -> SongCatalog {
        var next = catalog
        var map = next.slideMacros ?? [:]
        for slide in slides {
            var list = effective(slide, in: catalog)
            if !list.contains(macroID) { list.append(macroID) }
            map[slide.id.uuidString] = list
        }
        next.slideMacros = map
        return next
    }

    /// Removes one macro from every selected slide, including one that came from the template.
    public static func removing(_ macroID: String, from slides: [PlanSlide], in catalog: SongCatalog) -> SongCatalog {
        var next = catalog
        var map = next.slideMacros ?? [:]
        for slide in slides {
            map[slide.id.uuidString] = effective(slide, in: catalog).filter { $0 != macroID }
        }
        next.slideMacros = map
        return next
    }

    /// Macros on any of the selected slides, for the Remove menu.
    public static func union(_ slides: [PlanSlide], in catalog: SongCatalog) -> [String] {
        var seen: [String] = []
        for slide in slides { for id in effective(slide, in: catalog) where !seen.contains(id) { seen.append(id) } }
        return seen
    }

    /// Sets the macros a template (item type) applies to its slides by default.
    public static func settingTemplate(_ type: ItemType, macroIDs: [String], in catalog: SongCatalog) -> SongCatalog {
        var next = catalog
        var map = next.templateMacros ?? [:]
        map[type.rawValue] = macroIDs.isEmpty ? nil : macroIDs
        next.templateMacros = map.isEmpty ? nil : map
        return next
    }

    /// Back to the template: forgets the slides' own lists.
    public static func resetting(_ slides: [PlanSlide], in catalog: SongCatalog) -> SongCatalog {
        var next = catalog
        for slide in slides { next.slideMacros?[slide.id.uuidString] = nil }
        return next
    }

    /// The actions to run when this slide goes live, in order.
    public static func actions(for slide: PlanSlide, in catalog: SongCatalog) -> [String] {
        effective(slide, in: catalog).compactMap { MacroLibrary.macro($0, in: catalog) }.flatMap(\.actions)
    }
}

/// Click rules for the slide grid, like ProPresenter: a plain click goes live and selects one slide,
/// Command-click adds or removes a slide, Shift-click selects a run from the last click.
public struct SlideSelection: Equatable {
    public var selected: Set<Int>
    public var anchor: Int?

    public init(selected: Set<Int> = [], anchor: Int? = nil) {
        self.selected = selected
        self.anchor = anchor
    }

    /// Returns true when the click should also put the slide live.
    public mutating func click(_ index: Int, command: Bool, shift: Bool, visible: [Int]) -> Bool {
        if shift, let anchor, let a = visible.firstIndex(of: anchor), let b = visible.firstIndex(of: index) {
            selected = Set(visible[min(a, b)...max(a, b)])
            return false
        }
        if command {
            if selected.contains(index) { selected.remove(index) } else { selected.insert(index) }
            anchor = index
            return false
        }
        selected = [index]
        anchor = index
        return true
    }

    /// Right-click acts on the selection when the slide is in it, else on that slide alone.
    public mutating func target(forRightClickOn index: Int) -> [Int] {
        if !selected.contains(index) {
            selected = [index]
            anchor = index
        }
        return selected.sorted()
    }
}
