import AppKit
import IOSurface
import PresentationCore
import SwiftUI

struct BoothItem: Identifiable, Equatable {
    var id: Int
    var title: String
    var kind: String
    var selected: Bool
}

struct BoothThumb: Identifiable, Equatable {
    var id: Int
    var section: String
    var lines: String
    var selected: Bool
    var tone: SectionTone
    /// Names of the macros this slide fires when it goes live.
    var macros: [String] = []
}

struct BoothChoice: Identifiable, Equatable {
    var id: String
    var title: String
}

enum BoothPalette {
    static let canvas = Color(red: 0.07, green: 0.08, blue: 0.10)
    static let panel = Color(red: 0.11, green: 0.12, blue: 0.15)
    static let amber = Color(red: 0.91, green: 0.66, blue: 0.29)
    static let ink = Color.white

    static func color(for tone: SectionTone) -> Color {
        switch tone {
        case .verse: return Color(red: 0.29, green: 0.52, blue: 0.75)
        case .chorus: return Color(red: 0.86, green: 0.55, blue: 0.22)
        case .bridge: return Color(red: 0.30, green: 0.62, blue: 0.48)
        case .other: return Color(red: 0.48, green: 0.42, blue: 0.62)
        }
    }
}

enum BoothBuilder {
    static func kindTitle(_ kind: String) -> String {
        switch kind {
        case "song": return "Song"
        case "welcome": return "Welcome"
        case "announcement": return "Announcement"
        default: return kind.capitalized
        }
    }

    static func items(catalog: SongCatalog, currentItem: Int) -> [BoothItem] {
        catalog.order.enumerated().map { index, item in
            BoothItem(id: index, title: item.title, kind: kindTitle(item.kind), selected: index == currentItem)
        }
    }

    static func thumbs(plan: ServicePlan, item: Int, liveIndex: Int) -> [BoothThumb] {
        plan.slides.enumerated().compactMap { index, slide in
            guard slide.itemIndex == item else { return nil }
            return BoothThumb(
                id: index,
                section: slide.sectionLabel,
                lines: slide.lines.joined(separator: "\n"),
                selected: index == liveIndex,
                tone: SectionTone.tone(for: slide.sectionLabel)
            )
        }
    }

    static func background(in catalog: SongCatalog) -> (RGBAColor, RGBAColor) {
        if let background = catalog.activeBackground {
            return (background.top, background.bottom)
        }
        return (.black, .black)
    }

    static func liveModel(catalog: SongCatalog, session: OperatorSession, backgroundPath: String? = nil, logoPath: String? = nil, placement: LogoPlacement? = nil, backgroundScale: String = "fill", live: LiveBackground? = nil) -> AudienceModel {
        let colors = live.map { ($0.top, $0.bottom) } ?? background(in: catalog)
        let backgroundPath = live != nil ? live?.mediaPath : backgroundPath
        let blackout = LayerKind.stackOrder.allSatisfy { session.cleared.contains($0) }
        let slide = session.liveSlide
        let look = placement ?? .legacyCenter
        return AudienceModel(
            lines: slide?.lines ?? [],
            reference: slide?.reference ?? "",
            top: colors.0,
            bottom: colors.1,
            clearWords: session.cleared.contains(.slide) || session.showingLogo,
            clearBackground: session.cleared.contains(.background),
            logo: session.showingLogo && !blackout,
            logoText: catalog.organizationName,
            logoImagePath: session.showingLogo ? logoPath : nil,
            backgroundImagePath: blackout ? nil : backgroundPath,
            logoX: look.x,
            logoY: look.y,
            logoScale: look.scale,
            logoOpacity: look.opacity,
            logoFade: session.showingLogo ? look.fadeIn : look.fadeOut,
            backgroundScale: backgroundScale,
            usesLiveMotion: (live?.isVideo ?? false) && !blackout && !session.cleared.contains(.background),
            blackout: blackout,
            placeholder: ""
        )
    }

    static func nextModel(catalog: SongCatalog, session: OperatorSession) -> AudienceModel {
        let colors = background(in: catalog)
        let slide = session.nextSlide
        return AudienceModel(
            lines: slide?.lines ?? [],
            reference: slide?.reference ?? "",
            top: colors.0,
            bottom: colors.1,
            clearWords: false,
            clearBackground: false,
            logo: false,
            logoText: "",
            blackout: false,
            placeholder: slide == nil ? "End of service" : ""
        )
    }
}

struct BoothScreen: View {
    var organization: String
    var serviceTitle: String
    var status: String
    var items: [BoothItem]
    var itemTitle: String
    var thumbs: [BoothThumb]
    var live: AudienceModel
    var upcoming: AudienceModel
    var slidePosition: String
    var audienceChoices: [BoothChoice]
    var audienceSelection: String
    var backgroundName: String
    var backgrounds: [BoothChoice]
    var onSelectItem: (Int) -> Void
    var onSelectSlide: (Int) -> Void
    var onBack: () -> Void
    var onNext: () -> Void
    var onClearWords: () -> Void
    var onClearBackground: () -> Void
    var onLogo: () -> Void
    var onClearAll: () -> Void
    var onAudience: (String) -> Void
    var onBackground: (String) -> Void
    var scriptureText: Binding<String> = .constant("")
    var translations: [String] = ["KJV", "WEB", "ASV"]
    var translation: String = "KJV"
    var onTranslation: (String) -> Void = { _ in }
    var maxCharacters: Int = 0
    var onMaxCharacters: (Int) -> Void = { _ in }
    var onScripture: (String) -> Void = { _ in }
    var onDropItem: (Int, [URL]) -> Void = { _, _ in }
    var onDropSlide: (Int, [URL]) -> Void = { _, _ in }
    var logoTitle: String = "Logo"
    var logoChoices: [BoothChoice] = []
    var logoChoice: String = ""
    var onLogoChoice: (String) -> Void = { _ in }
    var liveSurface: IOSurface? = nil
    var layerStatuses: [OperatorLayerStatus] = []
    var macroChoices: [BoothChoice] = []
    var macrosOnSlides: ([Int]) -> [BoothChoice] = { _ in [] }
    var onAddMacro: (String, [Int]) -> Void = { _, _ in }
    var onRemoveMacro: (String, [Int]) -> Void = { _, _ in }
    var onResetMacros: ([Int]) -> Void = { _ in }
    @State private var picked = SlideSelection()

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                serviceColumn
                slideColumn
                previewColumn
            }
            .padding(12)
            transport
            outputBar
        }
        .background(BoothPalette.canvas)
        .foregroundStyle(BoothPalette.ink)
    }

    private var serviceColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Service")
                .font(.headline)
            Text(serviceTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            if items.isEmpty {
                Text(ShowHelp.emptyService)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(ShowHelp.emptyService)
            }
            FittingStack {
                VStack(spacing: 4) {
                    ForEach(items) { item in
                        HStack(spacing: 0) {
                            Rectangle()
                                .fill(item.selected ? BoothPalette.amber : Color.clear)
                                .frame(width: 4)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.subheadline.weight(.semibold))
                                    .multilineTextAlignment(.leading)
                                Text(item.kind)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .background(item.selected ? Color.white.opacity(0.10) : Color.white.opacity(0.04))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                        .onTapGesture { onSelectItem(item.id) }
                        .accessibilityLabel("\(item.title), \(item.kind)")
                        .accessibilityAddTraits(.isButton)
                    }
                }
            }
        }
        .padding(12)
        .frame(minWidth: 250, maxWidth: 250, maxHeight: .infinity, alignment: .top)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            loadDrop(providers) { onDropItem(items.first { $0.selected }?.id ?? 0, $0) }
        }
    }

    private var slideColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(itemTitle.isEmpty ? "No item" : itemTitle)
                        .font(.title3.weight(.semibold))
                    Text(slidePosition)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                legend
            }
            if thumbs.isEmpty {
                Text(ShowHelp.emptySlides)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(ShowHelp.emptySlides)
            }
            FittingStack {
                slideGrid
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            loadDrop(providers) { onDropSlide(thumbs.first { $0.selected }?.id ?? 0, $0) }
        }
    }

    private var slideGrid: some View {
        let columns = 3
        let rows = stride(from: 0, to: thumbs.count, by: columns).map { start in
            Array(thumbs[start..<min(start + columns, thumbs.count)])
        }
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 10) {
                    ForEach(row) { thumb in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(thumb.section)
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(BoothPalette.color(for: thumb.tone))
                            Text(thumb.lines)
                                .font(.caption)
                                .multilineTextAlignment(.leading)
                                .lineLimit(4)
                                .frame(maxWidth: .infinity, minHeight: 52, alignment: .topLeading)
                                .padding(.horizontal, 8)
                                .padding(.bottom, thumb.macros.isEmpty ? 8 : 0)
                            if !thumb.macros.isEmpty {
                                Label(thumb.macros.joined(separator: ", "), systemImage: "bolt.fill")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(BoothPalette.amber)
                                    .lineLimit(1)
                                    .padding(.horizontal, 8)
                                    .padding(.bottom, 6)
                            }
                        }
                        .background(picked.selected.contains(thumb.id) && picked.selected.count > 1 ? Color.accentColor.opacity(0.28) : Color.black.opacity(0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(strokeColor(thumb), lineWidth: thumb.selected || picked.selected.contains(thumb.id) ? 2 : 1)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            let flags = NSEvent.modifierFlags
                            if picked.click(thumb.id, command: flags.contains(.command), shift: flags.contains(.shift), visible: thumbs.map(\.id)) {
                                onSelectSlide(thumb.id)
                            }
                        }
                        .contextMenu { macroMenu(for: thumb.id) }
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("\(thumb.section) slide\(thumb.macros.isEmpty ? "" : ", macros " + thumb.macros.joined(separator: ", "))")
                        .accessibilityAddTraits(.isButton)
                    }
                    if row.count < columns {
                        ForEach(0..<(columns - row.count), id: \.self) { _ in
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }

    private func strokeColor(_ thumb: BoothThumb) -> Color {
        if thumb.selected { return BoothPalette.amber }
        if picked.selected.contains(thumb.id) && picked.selected.count > 1 { return Color.accentColor }
        return Color.white.opacity(0.08)
    }

    /// Right-click on a slide: add or remove a macro on every selected slide (Command/Shift-click to select several).
    @ViewBuilder
    private func macroMenu(for index: Int) -> some View {
        let targets = picked.selected.contains(index) ? picked.selected.sorted() : [index]
        let label = targets.count == 1 ? "this slide" : "\(targets.count) selected slides"
        Text("Macros on \(label)")
        Menu("Add Macro") {
            ForEach(macroChoices) { choice in
                Button(choice.title) { onAddMacro(choice.id, targets) }
            }
        }
        let present = macrosOnSlides(targets)
        Menu("Remove Macro") {
            ForEach(present) { choice in
                Button(choice.title) { onRemoveMacro(choice.id, targets) }
            }
        }
        .disabled(present.isEmpty)
        Button("Use template macros") { onResetMacros(targets) }
    }

    private var legend: some View {
        HStack(spacing: 8) {
            legendChip("Verse", .verse)
            legendChip("Chorus", .chorus)
            legendChip("Bridge", .bridge)
        }
    }

    private func legendChip(_ title: String, _ tone: SectionTone) -> some View {
        HStack(spacing: 4) {
            Circle().fill(BoothPalette.color(for: tone)).frame(width: 8, height: 8)
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
    }

    private var previewColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            previewBlock(caption: "Live", model: live)
            previewBlock(caption: "Next", model: upcoming)
            Spacer(minLength: 0)
        }
        .frame(minWidth: 380, maxWidth: 380, maxHeight: .infinity, alignment: .top)
    }

    private func previewBlock(caption: String, model: AudienceModel) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(caption)
                .font(.caption.weight(.bold))
                .foregroundStyle(caption == "Live" ? BoothPalette.amber : .secondary)
            AudienceFrame(model: model, surface: caption == "Live" ? liveSurface : nil)
                .frame(height: caption == "Live" ? 214 : 140)
                .accessibilityLabel(caption == "Live" ? "Live slide" : "Next slide")
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
    }

    private var transport: some View {
        HStack(spacing: 10) {
            transportButton("Back", hint: "Left arrow", fill: Color.white.opacity(0.08), foreground: .white, action: onBack)
            transportButton("Next", hint: "Space or right arrow", fill: BoothPalette.amber, foreground: .black, action: onNext)
            Spacer(minLength: 8)
            layerClearButton("Clear Slide", layerID: "slide", action: onClearWords)
            layerClearButton("Clear Background", layerID: "background", action: onClearBackground)
            VStack(spacing: 1) {
                layerClearButton(logoTitle, layerID: "logo", action: onLogo)
                Text("L")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            clearButton("Clear All", action: onClearAll)
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .background(Color.black.opacity(0.35))
    }

    private func transportButton(_ title: String, hint: String, fill: Color, foreground: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(title).font(.title2.weight(.bold))
                Text(hint).font(.caption2).opacity(0.75)
            }
            .frame(width: 180, height: 64)
            .background(fill)
            .foregroundStyle(foreground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    /// A clear button with its layer's current state written underneath.
    private func layerClearButton(_ title: String, layerID: String, action: @escaping () -> Void) -> some View {
        let status = layerStatuses.first { $0.id == layerID }
        return VStack(spacing: 3) {
            clearButton(title, action: action)
            if let status {
                HStack(spacing: 4) {
                    Circle()
                        .fill(status.isLive ? Color.green : Color.white.opacity(0.25))
                        .frame(width: 7, height: 7)
                    Text("\(status.title): \(status.detail)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .accessibilityLabel("\(status.title) layer \(status.detail)")
            }
        }
    }

    private func clearButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(minWidth: 88, minHeight: 44)
                .padding(.horizontal, 8)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    var outputBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                choiceRow(title: "Audience", choices: audienceChoices, selected: audienceSelection, action: onAudience)
                if !logoChoices.isEmpty {
                    choiceRow(title: "Logo", choices: logoChoices, selected: logoChoice, action: onLogoChoice)
                }
                Spacer()
                Text(organization).font(.caption).foregroundStyle(.secondary)
                Text(status).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            HStack(spacing: 12) {
            choiceRow(title: "Bible", choices: translations.map { BoothChoice(id: $0, title: $0) }, selected: translation, action: onTranslation)
            choiceRow(
                title: "Wrap",
                choices: [BoothChoice(id: "0", title: "None"), BoothChoice(id: "60", title: "60"), BoothChoice(id: "90", title: "90"), BoothChoice(id: "120", title: "120")],
                selected: String(maxCharacters),
                action: { onMaxCharacters(Int($0) ?? 0) }
            )
            TextField("John 3:16-18", text: scriptureText)
                .textFieldStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: 180)
                .background(Color.white.opacity(0.08))
                .clipShape(Capsule())
                .accessibilityLabel("Scripture reference")
            Button("Scripture") { onScripture(scriptureText.wrappedValue) }
                .buttonStyle(.plain)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.08))
                .foregroundStyle(.white)
                .clipShape(Capsule())
            Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func loadDrop(_ providers: [NSItemProvider], assign: @escaping ([URL]) -> Void) -> Bool {
        var urls: [URL] = []
        let group = DispatchGroup()
        for provider in providers {
            group.enter()
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url { urls.append(url) }
                group.leave()
            }
        }
        group.notify(queue: .main) { assign(urls) }
        return !providers.isEmpty
    }

    private func choiceRow(title: String, choices: [BoothChoice], selected: String, action: @escaping (String) -> Void) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(choices) { choice in
                Button(choice.title) { action(choice.id) }
                    .buttonStyle(.plain)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(choice.id == selected ? BoothPalette.amber : Color.white.opacity(0.08))
                    .foregroundStyle(choice.id == selected ? Color.black : Color.white)
                    .clipShape(Capsule())
            }
        }
    }
}

/// Uses a plain stack when the content fits, so an offscreen render still draws every row.
private struct FittingStack<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content()
            ScrollView { content() }
        }
    }
}
