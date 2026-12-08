import AppKit
import PresentationCore
import SwiftUI
import UniformTypeIdentifiers

struct MediaBinLibraryView: View {
    @ObservedObject var engine: Engine
    var currentItem: Int
    @State private var query = ""
    @State private var kind = "all"
    @State private var folderID: String?
    @State private var playlistID: String?
    @State private var selectedID: String?
    @State private var folderName = ""
    @State private var playlistName = ""
    @State private var trimStart = "0"
    @State private var trimEnd = ""

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            sidebar
            browser
            inspector
        }
        .padding(12)
        .background(BoothPalette.canvas)
        .onChange(of: selectedID) { _, _ in loadTrim() }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            loadDrop(providers) { urls in
                engine.importMedia(urls: urls)
            }
        }
    }

    private var visibleItems: [MediaItem] {
        engine.bin.search(
            text: query,
            kind: kind == "all" ? nil : LibraryMediaKind(rawValue: kind),
            folderID: playlistID == nil ? folderID : nil,
            playlistID: playlistID
        )
    }

    private var selected: MediaItem? {
        engine.bin.items.first { $0.id == selectedID }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Library")
                .font(.headline)
            sidebarButton("All media", selected: folderID == nil && playlistID == nil) {
                folderID = nil
                playlistID = nil
            }
            Text("Folders")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(engine.bin.folders) { folder in
                sidebarButton(folder.name, selected: folderID == folder.id && playlistID == nil) {
                    folderID = folder.id
                    playlistID = nil
                }
                .onDrop(of: [.text], isTargeted: nil) { providers in
                    loadText(providers) { text in
                        guard text.hasPrefix("item:") else { return }
                        let id = String(text.dropFirst(5))
                        _ = try? engine.mediaLibrary.move(itemID: id, folderID: folder.id)
                    }
                }
            }
            HStack {
                TextField("New folder", text: $folderName)
                    .textFieldStyle(.roundedBorder)
                Button("Add") { addFolder() }
                    .buttonStyle(.bordered)
            }
            Text("Playlists")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 6)
            ForEach(engine.bin.playlists) { playlist in
                sidebarButton(playlist.name, selected: playlistID == playlist.id) {
                    playlistID = playlist.id
                    folderID = nil
                }
                .onDrop(of: [.text], isTargeted: nil) { providers in
                    loadText(providers) { text in
                        guard text.hasPrefix("item:") else { return }
                        let id = String(text.dropFirst(5))
                        _ = try? engine.mediaLibrary.addToPlaylist(itemID: id, playlistID: playlist.id)
                    }
                }
            }
            HStack {
                TextField("New playlist", text: $playlistName)
                    .textFieldStyle(.roundedBorder)
                Button("Add") { addPlaylist() }
                    .buttonStyle(.bordered)
            }
            Spacer(minLength: 0)
            Text("Drop files or a folder here. Video and audio stay muted.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(width: 240)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var browser: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Media Bin")
                    .font(.headline)
                Spacer()
                Picker("Type", selection: $kind) {
                    Text("All").tag("all")
                    Text("Images").tag(LibraryMediaKind.image.rawValue)
                    Text("Video").tag(LibraryMediaKind.video.rawValue)
                    Text("Audio").tag(LibraryMediaKind.audio.rawValue)
                }
                .pickerStyle(.segmented)
                .frame(width: 320)
            }
            TextField("Search", text: $query)
                .textFieldStyle(.roundedBorder)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(visibleItems) { item in
                        Button {
                            selectedID = item.id
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name).font(.subheadline.weight(.semibold))
                                    Text(meta(item))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(item.kind.title)
                                    .font(.caption2.weight(.semibold))
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(item.id == selectedID ? Color.white.opacity(0.12) : Color.white.opacity(0.04))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if item.kind != .audio { MediaBinItemMenu(engine: engine, item: item, playlistID: playlistID) }
                        }
                        .onDrag { NSItemProvider(object: NSString(string: "item:\(item.id)")) }
                    }
                }
            }
            HStack {
                Button("Import files or folder") { pickMedia() }
                    .buttonStyle(.borderedProminent)
                Button("Import logo") { pickLogo() }
                    .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var inspector: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let selected {
                Text(selected.name)
                    .font(.headline)
                Text(meta(selected))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Loop", isOn: loopBinding(selected))
                    .disabled(selected.kind == .image)
                HStack {
                    Text("Start")
                    TextField("0", text: $trimStart)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 64)
                    Text("End")
                    TextField("end", text: $trimEnd)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 64)
                    Button("Set") { applyTrim(selected) }
                        .buttonStyle(.bordered)
                }
                .font(.caption)
                Picker("Scale", selection: scaleBinding(selected)) {
                    ForEach(MediaScale.allCases, id: \.self) { scale in
                        Text(scale.title).tag(scale)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(selected.kind == .audio)
                if selected.kind != .audio {
                    Picker("Behavior", selection: Binding(
                        get: { engine.bin.items.first { $0.id == selected.id }?.settings.behavior ?? .background },
                        set: { engine.updateMediaBinItem(selected.id, MediaSettingsPatch(behavior: $0)) }
                    )) {
                        ForEach(MediaBehavior.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                if selected.kind == .video {
                    Picker("Playback", selection: backgroundBinding(selected)) {
                        ForEach(MediaBackgroundMode.allCases, id: \.self) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                HStack {
                    Button(selected.settings.transport == .playing ? "Playing" : "Play") { transport(selected, "play") }
                        .buttonStyle(.borderedProminent)
                        .disabled(selected.kind == .image)
                    Button("Pause") { transport(selected, "pause") }
                        .buttonStyle(.bordered)
                        .disabled(selected.kind == .image)
                }
                if let duration = selected.duration, duration > 0, selected.kind != .image {
                    Slider(value: positionBinding(selected), in: 0...max(duration, 0.1))
                }
                Text(selected.kind == .audio ? "Audio stays muted." : "Playback stays muted.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Button("Use on this item") { useOnItem(selected) }
                    .buttonStyle(.bordered)
                    .disabled(!selected.canBeBackground)
                if let playlistID {
                    Button("Add to playlist") {
                        _ = try? engine.mediaLibrary.addToPlaylist(itemID: selected.id, playlistID: playlistID)
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                Text("Select a file")
                    .font(.headline)
                Text("Loop, trim, fit, and play live here. Nothing is sent to the speakers.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Divider().overlay(Color.white.opacity(0.08))
            logoSection
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: 280)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var logoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Logo")
                .font(.headline)
            if engine.bin.logos.logos.isEmpty {
                Text("Import a PNG or JPEG. Press L on the Show screen to toggle it.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            ForEach(engine.bin.logos.logos) { logo in
                Button {
                    engine.useLogo(logo.id)
                } label: {
                    HStack {
                        Text(logo.name).lineLimit(1)
                        Spacer()
                        if logo.id == engine.bin.logos.activeID {
                            Text("Active").font(.caption2)
                        }
                    }
                }
                .buttonStyle(.plain)
                .font(.subheadline)
            }
            if engine.bin.logos.active != nil {
                HStack {
                    Button("Full screen") { engine.useLogoPreset(LogoPreset.fullScreen.rawValue) }
                    Button("Corner") { engine.useLogoPreset(LogoPreset.cornerBug.rawValue) }
                }
                .buttonStyle(.bordered)
                .font(.caption)
                HStack {
                    Text("Fade")
                        .font(.caption)
                    Text(String(format: "%.1fs", engine.logoPlacement.fadeIn))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Stepper("In", value: fadeBinding, in: 0...10, step: 0.1)
                        .labelsHidden()
                }
            }
            Button(engine.showingLogo ? "Hide logo" : "Show logo") { engine.toggleLogo() }
                .buttonStyle(.borderedProminent)
            Text("L toggles the logo.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func sidebarButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(selected ? Color.white.opacity(0.12) : Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private func meta(_ item: MediaItem) -> String {
        var parts = [item.kind.title]
        if let duration = item.duration, duration > 0 {
            let total = Int(duration.rounded())
            parts.append(String(format: "%d:%02d", total / 60, total % 60))
        }
        if let width = item.width, let height = item.height, width > 0, height > 0 {
            parts.append("\(width)×\(height)")
        }
        parts.append(item.settings.transport.title)
        return parts.joined(separator: " · ")
    }

    private func loopBinding(_ item: MediaItem) -> Binding<Bool> {
        Binding(
            get: { engine.bin.items.first { $0.id == item.id }?.settings.loop ?? item.settings.loop },
            set: { value in
                _ = try? engine.mediaLibrary.updateSettings(id: item.id, patch: MediaSettingsPatch(loop: value))
            }
        )
    }

    private func scaleBinding(_ item: MediaItem) -> Binding<MediaScale> {
        Binding(
            get: { engine.bin.items.first { $0.id == item.id }?.settings.scale ?? item.settings.scale },
            set: { value in
                _ = try? engine.mediaLibrary.updateSettings(id: item.id, patch: MediaSettingsPatch(scale: value))
            }
        )
    }

    private func backgroundBinding(_ item: MediaItem) -> Binding<MediaBackgroundMode> {
        Binding(
            get: { engine.bin.items.first { $0.id == item.id }?.settings.background ?? item.settings.background },
            set: { value in
                _ = try? engine.mediaLibrary.updateSettings(id: item.id, patch: MediaSettingsPatch(background: value))
            }
        )
    }

    private func positionBinding(_ item: MediaItem) -> Binding<Double> {
        Binding(
            get: { engine.bin.items.first { $0.id == item.id }?.settings.position ?? item.settings.position },
            set: { value in
                _ = try? engine.mediaLibrary.updateSettings(id: item.id, patch: MediaSettingsPatch(position: value))
            }
        )
    }

    private var fadeBinding: Binding<Double> {
        Binding(
            get: { engine.logoPlacement.fadeIn },
            set: { value in
                _ = try? engine.mediaLibrary.setLogoFade(fadeIn: value, fadeOut: value)
            }
        )
    }

    private func loadTrim() {
        guard let selected else {
            trimStart = "0"
            trimEnd = ""
            return
        }
        trimStart = String(format: "%.2f", selected.settings.trimStart)
        if let end = selected.settings.trimEnd {
            trimEnd = String(format: "%.2f", end)
        } else {
            trimEnd = ""
        }
    }

    private func applyTrim(_ item: MediaItem) {
        let start = Double(trimStart) ?? 0
        let end = Double(trimEnd)
        _ = try? engine.mediaLibrary.updateSettings(
            id: item.id,
            patch: MediaSettingsPatch(trimStart: start, trimEnd: end, clearTrimEnd: trimEnd.trimmingCharacters(in: .whitespaces).isEmpty)
        )
    }

    private func transport(_ item: MediaItem, _ action: String, position: Double? = nil) {
        let scrubAt = position ?? item.settings.position
        do {
            _ = try engine.mediaLibrary.setTransport(id: item.id, action: action, position: action == "scrub" ? scrubAt : position)
        } catch {
            engine.statusLine = error.localizedDescription
        }
    }

    private func useOnItem(_ item: MediaItem) {
        do {
            _ = try engine.mediaLibrary.setBackground(itemID: item.id, orderIndex: currentItem, slideID: nil)
        } catch {
            engine.statusLine = error.localizedDescription
        }
    }

    private func addFolder() {
        do {
            _ = try engine.mediaLibrary.addFolder(name: folderName, parentID: folderID)
            folderName = ""
        } catch {
            engine.statusLine = error.localizedDescription
        }
    }

    private func addPlaylist() {
        do {
            _ = try engine.mediaLibrary.addPlaylist(name: playlistName)
            playlistName = ""
        } catch {
            engine.statusLine = error.localizedDescription
        }
    }

    private func pickMedia() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.allowedContentTypes = [.image, .movie, .audio, .folder]
        panel.begin { response in
            guard response == .OK else { return }
            engine.importMedia(urls: panel.urls)
        }
    }

    private func pickLogo() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            engine.importLogo(url: url)
        }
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

    private func loadText(_ providers: [NSItemProvider], assign: @escaping (String) -> Void) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: NSString.self) { object, _ in
            guard let text = object as? String else { return }
            DispatchQueue.main.async { assign(text) }
        }
        return true
    }
}
