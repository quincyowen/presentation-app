import AppKit
import PresentationCore
import SwiftUI

struct OperatorView: View {
    @ObservedObject var engine: Engine
    @StateObject private var audience = AudienceController()
    @State private var mode = "Show"
    @State private var showAdd = false
    @State private var showSetup = false
    @State private var showPairing = false
    @State private var showPlanningCenter = false
    @State private var showEditors = false
    @State private var showSongEditor = false
    @State private var showAirPlay = false
    @State private var showShortcuts = false
    @State private var showMacros = false
    @State private var audienceChoice = ""
    @State private var remoteNDI = ""
    @State private var scriptureDraft = "John 3:16-18"

    var body: some View {
        VStack(spacing: 0) {
            header
            if mode == "Show" {
                MediaBinView(engine: engine)
            }
            if mode == "Library" {
                LibraryView(engine: engine)
            } else if mode == "Media Bin" {
                MediaBinLibraryView(engine: engine, currentItem: currentItem)
            } else {
                BoothScreen(
                    organization: engine.plan.organizationName,
                    serviceTitle: engine.plan.title,
                    status: engine.statusLine,
                    items: BoothBuilder.items(catalog: engine.catalog, currentItem: currentItem),
                    itemTitle: currentSlide?.itemTitle ?? "",
                    thumbs: BoothBuilder.thumbs(plan: engine.plan, item: currentItem, liveIndex: engine.liveIndex).map { thumb in
                        var thumb = thumb
                        thumb.macros = MacroLibrary.names(SlideMacros.effective(engine.plan.slides[thumb.id], in: engine.catalog), in: engine.catalog)
                        return thumb
                    },
                    live: pictureModel(session: session),
                    upcoming: nextModel,
                    slidePosition: slidePosition,
                    audienceChoices: audienceChoices,
                    audienceSelection: audienceChoice,
                    backgroundName: engine.catalog.activeBackgroundID,
                    backgrounds: engine.catalog.backgrounds.map { BoothChoice(id: $0.id, title: $0.name) },
                    onSelectItem: { engine.goToItem($0) },
                    onSelectSlide: { engine.go(to: $0) },
                    onBack: { engine.previous() },
                    onNext: { engine.next() },
                    onClearWords: { engine.clearWords() },
                    onClearBackground: { engine.clearBackground() },
                    onLogo: { engine.toggleLogo() },
                    onClearAll: { engine.clearAll() },
                    onAudience: { chooseAudience($0) },
                    onBackground: { engine.selectBackground(id: $0) },
                    scriptureText: $scriptureDraft,
                    translation: engine.scriptureTranslation,
                    onTranslation: { engine.scriptureTranslation = $0 },
                    maxCharacters: engine.scriptureMaxCharacters,
                    onMaxCharacters: { engine.scriptureMaxCharacters = $0 },
                    onScripture: { reference in
                        do { try engine.showScripture(reference) } catch { engine.statusLine = error.localizedDescription }
                    },
                    onDropItem: { index, urls in
                        guard let url = urls.first else { return }
                        engine.importMedia(urls: [url])
                        if let path = engine.catalog.media?.last?.path { engine.assignMedia(path: path, toItem: index) }
                    },
                    onDropSlide: { index, urls in
                        guard let url = urls.first else { return }
                        engine.importMedia(urls: [url])
                        if let path = engine.catalog.media?.last?.path { engine.assignMedia(path: path, toSlide: index) }
                    },
                    logoTitle: engine.showingLogo ? "Hide logo" : "Logo",
                    logoChoices: engine.bin.logos.logos.isEmpty ? [] : [
                        BoothChoice(id: LogoPreset.fullScreen.rawValue, title: "Full screen"),
                        BoothChoice(id: LogoPreset.cornerBug.rawValue, title: "Corner"),
                    ],
                    logoChoice: engine.bin.logos.active?.placement.preset.rawValue ?? "",
                    onLogoChoice: { engine.useLogoPreset($0) },
                    liveSurface: engine.motionSurface(),
                    layerStatuses: engine.layerStatuses(),
                    macroChoices: engine.allMacros.map { BoothChoice(id: $0.id, title: $0.name) },
                    macrosOnSlides: { ids in engine.macroIDs(onSlides: ids).compactMap { id in engine.allMacros.first { $0.id == id }.map { BoothChoice(id: $0.id, title: $0.name) } } },
                    onAddMacro: { engine.addMacro($0, toSlides: $1) },
                    onRemoveMacro: { engine.removeMacro($0, fromSlides: $1) },
                    onResetMacros: { engine.resetMacros(slides: $0) }
                )
            }
        }
        .frame(minWidth: 1180, minHeight: 760)
        .background(BoothPalette.canvas)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showAdd) { AddOutputSheet(engine: engine).dismissibleSheet() }
        .sheet(isPresented: $showSetup) { setupSheet.dismissibleSheet() }
        .sheet(isPresented: $showPairing) { PairingSheet(engine: engine).dismissibleSheet() }
        .sheet(isPresented: $showPlanningCenter) { PlanningCenterSheet(engine: engine).dismissibleSheet() }
        .sheet(isPresented: $showEditors) { EditorsSheet(engine: engine).dismissibleSheet() }
        .sheet(isPresented: $showSongEditor) { SongEditorSheet(engine: engine).dismissibleSheet() }
        .sheet(isPresented: $showAirPlay) { AirPlaySheet(engine: engine).dismissibleSheet() }
        .sheet(isPresented: $showShortcuts) { ShortcutsSheet().dismissibleSheet() }
        .sheet(isPresented: $showMacros) { MacrosSheet(engine: engine).dismissibleSheet() }
        .onAppear {
            audience.open()
            audience.sync(audienceModel, surface: engine.motionSurface())
            keepOperatorOnPrimaryDisplay()
        }
        .onChange(of: audienceToken) { _, _ in
            audience.sync(audienceModel, surface: engine.motionSurface())
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Presentation")
                    .font(.title2.weight(.semibold))
                Text("\(engine.plan.organizationName) · \(engine.plan.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Picker("Mode", selection: $mode) {
                Text("Show").tag("Show")
                Text("Library").tag("Library")
                Text("Media Bin").tag("Media Bin")
            }
            .pickerStyle(.segmented)
            .frame(width: 280)
            Button("Macros") { showMacros = true }
            Button("Shortcuts") { showShortcuts = true }
                .accessibilityLabel("Keyboard shortcuts")
            Button("AirPlay") { showAirPlay = true }
            Button("Song") { showSongEditor = true }
            Button("Editors") { showEditors = true }
            Button("Planning Center") { showPlanningCenter = true }
            Button("Pair phone") { showPairing = true }
                .buttonStyle(.bordered)
            Button("Setup") { showSetup = true }
                .buttonStyle(.bordered)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.28))
        .foregroundStyle(.white)
    }

    private var currentSlide: PlanSlide? {
        engine.plan.slides.indices.contains(engine.liveIndex) ? engine.plan.slides[engine.liveIndex] : nil
    }

    private var currentItem: Int { currentSlide?.itemIndex ?? 0 }

    private var slidePosition: String {
        let total = engine.plan.slides.count
        guard total > 0 else { return "No slides" }
        return "Slide \(engine.liveIndex + 1) of \(total)"
    }

    private var session: OperatorSession {
        var cleared = engine.cleared
        if MediaBehavior.coversText(engine.liveMediaItem(), backgroundCleared: cleared.contains(.background)) {
            cleared.insert(.slide)
            cleared.insert(.lowerThird)
        }
        return OperatorSession(plan: engine.plan, liveIndex: engine.liveIndex, cleared: cleared, showingLogo: engine.showingLogo)
    }

    private var liveModel: AudienceModel {
        pictureModel(session: session)
    }

    private func pictureModel(session: OperatorSession) -> AudienceModel {
        BoothBuilder.liveModel(
            catalog: engine.catalog,
            session: session,
            backgroundPath: engine.liveBackgroundPath(),
            logoPath: engine.catalog.logoPath,
            placement: engine.logoPlacement,
            backgroundScale: engine.liveMediaItem()?.settings.scale.rawValue ?? "fill",
            live: engine.liveBackground()
        )
    }

    private var audienceModel: AudienceModel {
        var model = liveModel
        model.usesLiveMotion = engine.liveBackground().isVideo && !engine.cleared.contains(.background)
        return model
    }

    private var nextModel: AudienceModel {
        BoothBuilder.nextModel(catalog: engine.catalog, session: session)
    }

    private var audienceToken: String {
        let cleared = engine.cleared.map(\.rawValue).sorted().joined(separator: ",")
        let look = engine.logoPlacement
        return "\(engine.liveIndex)|\(engine.plan.slides.count)|\(engine.showingLogo)|\(cleared)|\(engine.catalog.activeBackgroundID)|\(look.preset.rawValue)|\(look.x)|\(look.y)|\(look.scale)|\(look.opacity)|\(engine.catalog.logoPath ?? "")"
    }

    private var audienceChoices: [BoothChoice] {
        var choices = [BoothChoice(id: "", title: "Window")]
        choices.append(contentsOf: engine.displays.map { BoothChoice(id: $0.id, title: $0.name) })
        return choices
    }

    private func chooseAudience(_ id: String) {
        if AudiencePlacement.keepDisplays(), !id.isEmpty {
            audienceChoice = ""
            _ = audience.place(displayID: nil)
            engine.statusLine = "Audience stays in a window. A physical display is not taken while PRESENTATION_KEEP_DISPLAYS is set."
            audience.sync(audienceModel, surface: engine.motionSurface())
            return
        }
        let accepted = audience.place(displayID: id.isEmpty ? nil : id)
        if accepted {
            audienceChoice = id
            if id.isEmpty {
                engine.statusLine = "Audience is in a window."
            } else if let name = engine.displays.first(where: { $0.id == id })?.name {
                engine.statusLine = "Audience is on \(name)."
            }
        } else {
            audienceChoice = ""
            _ = audience.place(displayID: nil)
            engine.statusLine = "That display is not available. Audience stays in a window."
        }
        audience.sync(audienceModel, surface: engine.motionSurface())
    }

    private func keepOperatorOnPrimaryDisplay() {
        guard AudiencePlacement.keepDisplays(), let screen = DisplayCatalog.primaryScreen() else { return }
        let frame = screen.visibleFrame
        for window in NSApp.windows where window.title == "Presentation" || window.title == "Stage" {
            var next = window.frame
            next.origin = NSPoint(x: frame.minX + 28, y: frame.maxY - next.height - 28)
            window.setFrame(next, display: true)
        }
    }

    private var setupSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Setup")
                .font(.title3.weight(.semibold))
            Text("NDI outputs keep running in the background. The audience picture is the window titled Audience, or a display you pick on the Show screen.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Add output") { showAdd = true }
                Button("Show audience window") {
                    audience.open()
                    audience.sync(audienceModel, surface: engine.motionSurface())
                }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(engine.outputs) { output in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(output.name).font(.subheadline.weight(.semibold))
                                Text("\(output.kind.title) · \(output.width)×\(output.height) · \(output.presetName)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Remove") { engine.removeOutput(output.id) }
                        }
                        .padding(8)
                        .background(Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            .frame(maxHeight: 220)
            HStack {
                Text("Live input")
                TextField("192.168.1.25:5961", text: $remoteNDI)
                Button("Use address") {
                    let address = remoteNDI.trimmingCharacters(in: .whitespaces)
                    guard !address.isEmpty else { return }
                    engine.selectInput(kind: .ndi, name: address, url: address, deviceID: "")
                }
            }
            Text(engine.plugins.map { "\($0.displayName): \($0.note)" }.joined(separator: "  ·  "))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .padding(20)
        .frame(width: 560, height: 480)
        .preferredColorScheme(.dark)
    }
}

private struct AddOutputSheet: View {
    @ObservedObject var engine: Engine
    @Environment(\.dismiss) private var dismiss
    @State private var name = "Output"
    @State private var kind: OutputKind = .ndiFull
    @State private var preset = "Audience"
    @State private var alpha = false
    @State private var alphaMode: AlphaMode = .straight
    @State private var rate = "60"
    @State private var display = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Add output").font(.title3)
            TextField("Name", text: $name)
            Picker("Kind", selection: $kind) {
                ForEach(OutputKind.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Picker("Preset", selection: $preset) {
                ForEach(engine.presets) { Text($0.name).tag($0.name) }
            }
            Picker("Frame rate", selection: $rate) {
                Text("60").tag("60")
                Text("59.94").tag("59.94")
                Text("30").tag("30")
                Text("29.97").tag("29.97")
            }
            Toggle("Include alpha", isOn: $alpha)
            Picker("Alpha type", selection: $alphaMode) {
                ForEach(AlphaMode.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            if kind == .physicalDisplay {
                Picker("Display", selection: $display) {
                    Text("Choose").tag("")
                    ForEach(engine.displays) { Text("\($0.name) \($0.width)×\($0.height)").tag($0.id) }
                }
                if AudiencePlacement.keepDisplays() {
                    Text("PRESENTATION_KEEP_DISPLAYS is set, so this display stays a window.")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            if kind == .ndiHX3 {
                switch engine.hx3Decision() {
                case .use(let settings):
                    Text("HX3 at \(settings.bitrateMbps) Mbps, \(settings.quality) quality.")
                        .font(.caption)
                case .fallback(let message):
                    Text(message).font(.caption).foregroundStyle(.orange)
                }
            }
            if kind == .decklink || kind == .aja {
                Text("Shown as unavailable until the vendor SDK is linked. These cards are not macOS displays.")
                    .font(.caption)
            }
            HStack {
                Button("Cancel") { dismiss() }
                Button("Add") { add() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 460)
    }

    private func add() {
        let fps: FrameRate
        switch rate {
        case "59.94": fps = .p5994
        case "30": fps = .p30
        case "29.97": fps = .p2997
        default: fps = .p60
        }
        let wantsDisplay = kind == .physicalDisplay && !display.isEmpty && !AudiencePlacement.keepDisplays()
        do {
            _ = try engine.addOutput(
                name: name,
                kind: wantsDisplay ? kind : (kind == .physicalDisplay ? .window : kind),
                width: 1920,
                height: 1080,
                fps: fps,
                alpha: alpha || preset == "Lower third",
                alphaMode: alphaMode,
                sourceName: name,
                groups: "",
                displayUUID: wantsDisplay ? display : nil,
                presetName: preset,
                timingMark: false
            )
            dismiss()
        } catch {
            engine.statusLine = error.localizedDescription
            dismiss()
        }
    }
}
