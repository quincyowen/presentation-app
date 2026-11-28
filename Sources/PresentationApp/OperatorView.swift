import AppKit
import CNDI
import PresentationCore
import SwiftUI

struct OperatorView: View {
    @ObservedObject var engine: Engine
    @State private var showAdd = false
    @State private var messageDraft = ""
    @State private var scriptureDraft = "jn 3 16-18"
    @State private var remoteNDI = ""
    @State private var mode = "Run"

    var body: some View {
        VStack(spacing: 0) {
            header
            Picker("Mode", selection: $mode) {
                Text("Run").tag("Run")
                Text("Build").tag("Build")
                Text("Tracks").tag("Tracks")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            if mode == "Build" {
                BuildView(engine: engine)
            } else if mode == "Tracks" {
                MultitrackView(engine: engine)
            } else {
            HStack(alignment: .top, spacing: 12) {
                serviceList
                previewPane
                livePane
            }
            .padding(12)
            controls
            outputBar
            }
            statsBar
        }
        .background(Color(red: 0.08, green: 0.09, blue: 0.1))
        .foregroundStyle(.white)
        .sheet(isPresented: $showAdd) { AddOutputSheet(engine: engine) }
        .onAppear {
            installKeys()
            keepWindowsOnPrimaryDisplay()
        }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            for provider in providers {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    guard let url else { return }
                    DispatchQueue.main.async { engine.importFiles([url]) }
                }
            }
            return true
        }
    }

    private var currentItem: Int {
        engine.plan.slides.indices.contains(engine.liveIndex) ? engine.plan.slides[engine.liveIndex].itemIndex : 0
    }

    private var serviceItems: [(index: Int, title: String, kind: String)] {
        var seen: [Int: (String, String)] = [:]
        for slide in engine.plan.slides where seen[slide.itemIndex] == nil {
            seen[slide.itemIndex] = (slide.itemTitle, slide.itemType.rawValue)
        }
        return seen.keys.sorted().map { ($0, seen[$0]!.0, seen[$0]!.1) }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Presentation").font(.title2.weight(.semibold))
                Text("\(engine.plan.organizationName) · \(engine.plan.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(engine.statusLine).font(.caption).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var serviceList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Service").font(.headline)
            if !engine.recoveredNote.isEmpty {
                Text(engine.recoveredNote).font(.caption).foregroundStyle(.yellow)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(serviceItems, id: \.index) { item in
                        Button { engine.goToItem(item.index) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.subheadline.weight(.semibold))
                                Text(item.kind).font(.caption2).foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(item.index == currentItem ? Color.white.opacity(0.16) : Color.white.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Button("Open sample service") {
                do { try engine.loadDemoService() } catch { engine.statusLine = error.localizedDescription }
            }
            Text("Slides").font(.headline)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                    ForEach(Array(engine.plan.slides.enumerated()), id: \.element.id) { index, slide in
                        Button { engine.go(to: index) } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(slide.sectionLabel).font(.caption.weight(.bold))
                                Text(slide.lines.joined(separator: " ")).font(.caption).lineLimit(3)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(sectionColor(slide.sectionLabel).opacity(engine.liveIndex == index ? 0.9 : 0.35))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Picker("Lines", selection: Binding(get: { engine.linesPerSlide }, set: { engine.setLinesPerSlide($0) })) {
                Text("1").tag(1)
                Text("2").tag(2)
                Text("4").tag(4)
            }
            .pickerStyle(.segmented)
        }
        .frame(minWidth: 280, maxWidth: 360)
    }

    private var previewPane: some View { textPane(title: "Preview · next", slide: engine.plan.slides.indices.contains(engine.previewIndex) ? engine.plan.slides[engine.previewIndex] : nil) }
    private var livePane: some View { textPane(title: "Program", slide: engine.plan.slides.indices.contains(engine.liveIndex) ? engine.plan.slides[engine.liveIndex] : nil) }

    private func textPane(title: String, slide: PlanSlide?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(Color.black)
                VStack(spacing: 8) {
                    if let slide {
                        if let path = slide.imagePath, !MediaKind.isVideo(path), let image = NSImage(contentsOfFile: path) {
                            Image(nsImage: image).resizable().scaledToFit().frame(maxHeight: 140)
                        }
                        Text(slide.itemTitle).font(.caption).foregroundStyle(.orange)
                        Text(slide.lines.joined(separator: "\n")).font(.title3).multilineTextAlignment(.center)
                        if let reference = slide.reference { Text(reference).font(.caption).foregroundStyle(.yellow) }
                        if slide.imagePath.map(MediaKind.isVideo) == true {
                            Text("Video").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding()
            }
            .frame(maxWidth: .infinity, minHeight: 220)
        }
        .frame(maxWidth: .infinity)
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            checklistBar
            HStack {
                Button("Previous") { engine.previous() }
                Button("Next") { engine.next() }.keyboardShortcut(.defaultAction)
                ForEach(LayerKind.allCases) { layer in
                    Button(layer.title) { engine.clear(layer) }
                        .background(engine.cleared.contains(layer) ? Color.clear : Color.red.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                Button("Clear all") { engine.clearAll() }
                Button("Clear to logo") { engine.clearToLogo() }
            }
            HStack {
                Button("Show announcement") { engine.announcement = "Welcome"; engine.cleared.remove(.announcements); engine.objectWillChange.send() }
                Button("Logo") { engine.showProp("logo") }
                Button("Sermon title") { engine.showProp("sermon") }
                Button("Sermon 20:00") { engine.startTimer(name: "Sermon", mode: "countdown", seconds: 20 * 60, until: nil) }
                Button("Clear timer") { engine.clearTimer(name: "") }
                TextField("Message", text: $messageDraft).frame(width: 220)
                Button("Show message") {
                    engine.showFilledMessage(template: messageDraft, fields: [:])
                }
                Button("Stage note") { engine.stageMessage = messageDraft; engine.refreshStage() }
                Button("Mask edges") { engine.maskEnabled = true; engine.cleared.remove(.mask) }
                Button("Audio cue") { engine.playCue() }
                Button("Audio bed") { engine.playBed() }
                Button(engine.sundayLock ? "Sunday lock on" : "Sunday lock off") { engine.setSundayLock(!engine.sundayLock) }
                Button("Resources") { engine.openResources() }
            }
            HStack {
                TextField("Scripture, such as jn 3 16-18", text: $scriptureDraft)
                Button("Show scripture") {
                    do { try engine.showScripture(scriptureDraft) } catch { engine.statusLine = error.localizedDescription }
                }
                ForEach(engine.presets) { preset in
                    Button(preset.name) { try? engine.applyLook(preset.name) }
                }
            }
            HStack {
                Text("Live input")
                Picker("Input", selection: Binding(get: {
                    engine.input.kind == .avFoundation ? "cam:\(engine.input.deviceID)" : engine.input.name
                }, set: { name in
                    if name.isEmpty { engine.selectInput(kind: .none, name: "", url: "", deviceID: "") }
                    else if name.hasPrefix("cam:") {
                        let id = String(name.dropFirst(4))
                        let label = CameraFeed.devices().first { $0.id == id }?.name ?? "Camera"
                        engine.selectInput(kind: .avFoundation, name: label, url: "", deviceID: id)
                    } else if let source = engine.sources.first(where: { cString($0.name) == name }) {
                        engine.selectInput(kind: .ndi, name: name, url: cString(source.url), deviceID: "")
                    }
                })) {
                    Text("None").tag("")
                    ForEach(CameraFeed.devices(), id: \.id) { camera in
                        Text("Camera: \(camera.name)").tag("cam:\(camera.id)")
                    }
                    ForEach(engine.sources, id: \.nameHash) { source in
                        Text(cString(source.name)).tag(cString(source.name))
                    }
                }
                .frame(maxWidth: 420)
                TextField("192.168.1.25:5961", text: $remoteNDI).frame(maxWidth: 180)
                Button("Use address") {
                    let address = remoteNDI.trimmingCharacters(in: .whitespaces)
                    guard !address.isEmpty else { return }
                    engine.selectInput(kind: .ndi, name: address, url: address, deviceID: "")
                }
                Picker("Bandwidth", selection: Binding(get: {
                    engine.inputBandwidth == 0 ? "lowest" : "highest"
                }, set: { engine.setInputBandwidth($0 == "lowest" ? 0 : 100) })) {
                    Text("Full").tag("highest")
                    Text("Low").tag("lowest")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 140)
                Text(engine.stats.inputConnected ? "Receiving" : "Waiting").font(.caption)
                Text(String(format: "latency %.1f ms", engine.stats.inputLatencyMilliseconds)).font(.caption)
            }
        }
        .padding(.horizontal, 12)
        .buttonStyle(.bordered)
    }

    private var checklistBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Before the service").font(.headline)
            ForEach(engine.checklist) { item in
                HStack(alignment: .firstTextBaseline) {
                    Text(item.ok ? "Ready" : "Check").font(.caption.weight(.bold)).foregroundStyle(item.ok ? .green : .orange).frame(width: 52, alignment: .leading)
                    Text(item.title).font(.caption.weight(.semibold))
                    Text(item.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            if !engine.networkWarning.isEmpty {
                Text(engine.networkWarning).font(.caption).foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, 12)
    }

    private var outputBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Outputs").font(.headline)
                Spacer()
                Button("Add output") { showAdd = true }
            }
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(engine.outputs) { output in
                        VStack(alignment: .leading, spacing: 6) {
                            SurfaceThumb(surface: engine.previewSurface(id: output.id), token: engine.frameToken, checkerboard: output.includeAlpha)
                                .frame(width: 240, height: 135)
                            Text("\(output.name) · \(output.kind.title)").font(.caption.weight(.semibold))
                            Text("\(output.width)×\(output.height) \(output.frameRate.label) fps · \(output.presetName)")
                                .font(.caption2).foregroundStyle(.secondary)
                            if output.includeAlpha {
                                Text("Alpha \(output.alphaMode.title)").font(.caption2)
                            }
                            Picker("Preset", selection: Binding(get: { output.presetName }, set: { name in try? engine.apply(preset: name, to: output.id) })) {
                                ForEach(engine.presets) { preset in Text(preset.name).tag(preset.name) }
                            }
                            .labelsHidden()
                            Button("Remove") { engine.removeOutput(output.id) }
                        }
                        .padding(8)
                        .background(Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
            if !engine.plugins.isEmpty {
                Text(engine.plugins.map { "\($0.displayName): \($0.note)" }.joined(separator: "  ·  "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
            Text("HX3: \(engine.hx3Status)").font(.caption2).foregroundStyle(.secondary)
        }
        .padding(12)
    }

    private var statsBar: some View {
        let text = String(
            format: "Compositor %.1f fps   GPU %.2f ms   CPU %.0f%% process / %.0f%% system   drops %llu   input frames %llu drops %llu   audio %@",
            engine.stats.fps,
            engine.stats.gpuMilliseconds,
            engine.processCPU,
            engine.systemCPU,
            engine.stats.dropped,
            engine.stats.inputFrames,
            engine.stats.inputDrops,
            engine.audioPlaying ? "playing" : "stopped"
        )
        return Text(text)
            .font(.caption.monospaced())
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(Color.black.opacity(0.45))
    }

    private func sectionColor(_ label: String) -> Color {
        let folded = label.lowercased()
        if folded.contains("chorus") { return .orange }
        if folded.contains("bridge") { return .green }
        if folded.contains("scripture") { return .purple }
        return .blue
    }

    private func keepWindowsOnPrimaryDisplay() {
        guard ProcessInfo.processInfo.environment["PRESENTATION_KEEP_DISPLAYS"] == "1",
              let screen = DisplayCatalog.primaryScreen() else { return }
        let frame = screen.visibleFrame
        for window in NSApp.windows where window.title == "Presentation" || window.title == "Stage" {
            var next = window.frame
            next.origin = NSPoint(x: frame.minX + 40, y: frame.maxY - next.height - 40)
            window.setFrame(next, display: true)
        }
    }

    private func installKeys() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if NSApp.keyWindow?.firstResponder is NSTextView { return event }
            switch event.keyCode {
            case 124, 49, 121: engine.next(); return nil
            case 123, 116: engine.previous(); return nil
            case 53: engine.clearAll(); return nil
            default: return event
            }
        }
    }
}

extension PASourceInfo {
    var nameHash: String { cString(name) }
    var nameString: String { cString(name) }
    var urlString: String { cString(url) }
}

struct SurfaceThumb: NSViewRepresentable {
    var surface: IOSurface?
    var token: Int
    var checkerboard: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = checkerboard ? NSColor.darkGray.cgColor : NSColor.black.cgColor
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        view.layer?.contents = surface
        _ = token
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
            }
            if kind == .ndiHX3 { Text(engine.hx3Status).foregroundStyle(.orange) }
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
        do {
            _ = try engine.addOutput(
                name: name,
                kind: kind,
                width: 1920,
                height: 1080,
                fps: fps,
                alpha: alpha || preset == "Lower third",
                alphaMode: alphaMode,
                sourceName: name,
                groups: "",
                displayUUID: display.isEmpty ? nil : display,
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
