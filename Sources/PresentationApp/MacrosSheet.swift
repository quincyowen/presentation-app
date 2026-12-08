import PresentationCore
import SwiftUI

/// Make macros and attach them to templates, so e.g. every scripture slide fires the scripture macro.
struct MacrosSheet: View {
    @ObservedObject var engine: Engine
    @State private var draftName = ""
    @State private var draftActions: [String] = []

    private static let templates: [ItemType] = [.song, .scripture, .sermon, .announcement, .media, .other]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Macros").font(.title2.weight(.semibold))
            Text("Select slides with Command- or Shift-click, then right-click to add or remove a macro on all of them. A template's macros apply to every slide of that kind unless the slide was changed.")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 18) {
                macroList
                templateList
            }
        }
        .padding(20)
        .frame(width: 760, height: 520, alignment: .topLeading)
    }

    private var actionChoices: [(id: String, title: String)] {
        CueLibrary.all.map { ("cue:\($0.id)", $0.name) }
            + [("logo:show", "Show logo"), ("logo:hide", "Hide logo")]
            + engine.mediaBinTiles().map { ("bin:\($0.id)", "Media Bin: \($0.title)") }
    }

    private func actionTitle(_ id: String) -> String { actionChoices.first { $0.id == id }?.title ?? id }

    private var macroList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("All macros").font(.headline)
            List {
                ForEach(engine.allMacros) { macro in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(macro.name)
                            Text(macro.actions.map(actionTitle).joined(separator: " → ")).font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if !macro.id.hasPrefix("builtin-") {
                            Button("Delete") { engine.deleteMacro(macro.id) }.buttonStyle(.borderless)
                        }
                    }
                }
            }
            .frame(height: 220)
            Text("New macro").font(.subheadline.weight(.semibold))
            TextField("Name, e.g. Scripture look", text: $draftName).textFieldStyle(.roundedBorder)
            Menu(draftActions.isEmpty ? "Add action" : draftActions.map(actionTitle).joined(separator: " → ")) {
                ForEach(actionChoices, id: \.id) { choice in
                    Button(choice.title) { draftActions.append(choice.id) }
                }
                if !draftActions.isEmpty {
                    Divider()
                    Button("Clear actions") { draftActions = [] }
                }
            }
            Button("Save macro") {
                engine.saveMacro(Macro(id: UUID().uuidString, name: draftName, actions: draftActions))
                draftName = ""
                draftActions = []
            }
            .disabled(draftName.trimmingCharacters(in: .whitespaces).isEmpty || draftActions.isEmpty)
        }
        .frame(width: 400)
    }

    private var templateList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Templates").font(.headline)
            ForEach(Self.templates, id: \.rawValue) { type in
                let ids = engine.catalog.templateMacros?[type.rawValue] ?? []
                HStack {
                    Text(type.rawValue.capitalized).frame(width: 100, alignment: .leading)
                    Menu(ids.isEmpty ? "No macro" : MacroLibrary.names(ids, in: engine.catalog).joined(separator: ", ")) {
                        ForEach(engine.allMacros) { macro in
                            Button((ids.contains(macro.id) ? "✓ " : "") + macro.name) {
                                engine.setTemplateMacros(type, ids.contains(macro.id) ? ids.filter { $0 != macro.id } : ids + [macro.id])
                            }
                        }
                    }
                    .accessibilityLabel("\(type.rawValue) template macros")
                }
            }
            Spacer()
        }
        .frame(width: 300)
    }
}
