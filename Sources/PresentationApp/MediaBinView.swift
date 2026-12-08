import AppKit
import PresentationCore
import SwiftUI
import UniformTypeIdentifiers

/// The Media Bin on the Show screen: what is live, the bin of imported images and videos, one click to go live, right-click for settings.
struct MediaBinView: View {
    @ObservedObject var engine: Engine
    @State private var thumbnails: [String: NSImage] = [:]
    @State private var dropTargeted = false
    /// "" = all media, "folder:<id>" or "playlist:<id>".
    @State private var scope = ""

    var body: some View {
        let state = engine.backgroundLayerState()
        let tiles = MediaBinPanel.filter(engine.mediaBinTiles(), mediaIDs: scopedIDs)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text("MEDIA BIN")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(BoothPalette.amber)
                Text(MediaBinPanel.liveLabel(state))
                    .font(.headline)
                    .foregroundStyle(.white)
                    .accessibilityLabel(MediaBinPanel.liveLabel(state))
                if state.cleared {
                    Text("Cleared")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.red.opacity(0.35))
                        .clipShape(Capsule())
                }
                Spacer()
                Picker("Show", selection: $scope) {
                    Text("All media").tag("")
                    ForEach(engine.bin.folders) { Text("Folder: \($0.name)").tag("folder:\($0.id)") }
                    ForEach(engine.bin.playlists) { Text("Playlist: \($0.name)").tag("playlist:\($0.id)") }
                }
                .frame(width: 200)
                .accessibilityLabel("Media Bin folder or playlist")
                Text("Click to go live. Right-click for settings. Drop images or videos here.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Import media…") { importMedia() }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Import media")
                Button("Clear Background") { engine.clearBackground() }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Clear Background")
            }
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(tiles) { tile in
                        Button { engine.chooseMediaBinTile(tile.id) } label: {
                            tileView(tile)
                        }
                        .buttonStyle(.plain)
                        .contextMenu { menu(for: tile) }
                        .accessibilityLabel("\(tile.kindLabel) \(tile.behavior.title.lowercased()) \(tile.title)\(tile.isLive ? ", live" : "")")
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.35))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.accentColor, lineWidth: dropTargeted ? 3 : 0)
        )
        .onDrop(of: [UTType.fileURL], isTargeted: $dropTargeted) { providers in
            handleDrop(providers)
        }
        .onAppear { loadThumbnails(tiles) }
        .onChange(of: tiles.map { $0.thumbnailPath ?? "" }) { _, _ in loadThumbnails(tiles) }
    }

    private var scopedIDs: Set<String>? {
        if scope.hasPrefix("folder:") {
            return Set(engine.bin.search(text: "", kind: nil, folderID: String(scope.dropFirst(7)), playlistID: nil).map(\.id))
        }
        if scope.hasPrefix("playlist:") {
            return Set(engine.bin.search(text: "", kind: nil, folderID: nil, playlistID: String(scope.dropFirst(9))).map(\.id))
        }
        return nil
    }

    @ViewBuilder
    private func menu(for tile: MediaBinTile) -> some View {
        Button("Go live") { engine.chooseMediaBinTile(tile.id) }
        if let id = tile.mediaID, let item = engine.bin.items.first(where: { $0.id == id }) {
            Divider()
            MediaBinItemMenu(engine: engine, item: item, playlistID: scope.hasPrefix("playlist:") ? String(scope.dropFirst(9)) : nil)
        }
    }

    private func loadThumbnails(_ tiles: [MediaBinTile]) {
        for tile in tiles {
            guard let path = tile.thumbnailPath, thumbnails[path] == nil else { continue }
            if let image = NSImage(contentsOfFile: path) { thumbnails[path] = image }
        }
    }

    private func tileView(_ tile: MediaBinTile) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let path = tile.thumbnailPath, let image = thumbnail(path) {
                        Image(nsImage: image).resizable().scaledToFill()
                    } else {
                        LinearGradient(
                            colors: [color(tile.top), color(tile.bottom)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        if tile.kind == .video {
                            Image(systemName: "play.rectangle.fill")
                                .font(.title)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                }
                .frame(width: 132, height: 74)
                .clipped()
                if tile.behavior == .foreground {
                    Text("FG")
                        .font(.caption2.weight(.heavy))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .padding(4)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .help("Foreground: covers the slide text while live")
                }
                if tile.isLive {
                    Text("LIVE")
                        .font(.caption2.weight(.heavy))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .padding(4)
                }
            }
            HStack(spacing: 4) {
                Text(tile.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text(tile.kindLabel)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 4)
        }
        .frame(width: 132)
        .background(Color.black.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(tile.isLive ? Color.red : Color.white.opacity(0.16), lineWidth: tile.isLive ? 3 : 1)
        )
    }

    private func color(_ rgba: RGBAColor?) -> Color {
        guard let rgba else { return Color(white: 0.15) }
        return Color(red: rgba.r, green: rgba.g, blue: rgba.b, opacity: rgba.a)
    }

    private func thumbnail(_ path: String) -> NSImage? {
        thumbnails[path]
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        let group = DispatchGroup()
        let lock = NSLock()
        var urls: [URL] = []
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                var url: URL?
                if let data = item as? Data { url = URL(dataRepresentation: data, relativeTo: nil) }
                else if let u = item as? URL { url = u }
                if let url { lock.lock(); urls.append(url); lock.unlock() }
            }
        }
        group.notify(queue: .main) {
            guard !urls.isEmpty else { return }
            let count = engine.importIntoMediaBin(urls: urls)
            if count == 0 { engine.statusLine = "No images or videos found in what you dropped." }
        }
        return true
    }

    private func importMedia() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .movie, .mpeg4Movie, .quickTimeMovie, .heic, .jpeg, .png]
        panel.message = "Choose images or videos (mp4, mov, m4v, jpg, png, heic) for the background."
        if panel.runModal() == .OK {
            engine.importIntoMediaBin(urls: panel.urls)
        }
    }
}

/// Right-click settings for one item in the Media Bin, like ProPresenter's media inspector.
struct MediaBinItemMenu: View {
    @ObservedObject var engine: Engine
    var item: MediaItem
    var playlistID: String?

    var body: some View {
        let id = item.id
        Picker("Behavior", selection: Binding(
            get: { item.settings.behavior },
            set: { engine.updateMediaBinItem(id, MediaSettingsPatch(behavior: $0)) }
        )) {
            ForEach(MediaBehavior.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        Picker("Scale", selection: Binding(
            get: { item.settings.scale },
            set: { engine.updateMediaBinItem(id, MediaSettingsPatch(scale: $0)) }
        )) {
            ForEach(MediaScale.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        if item.kind == .video {
            Toggle("Loop", isOn: Binding(
                get: { item.settings.loop },
                set: { engine.updateMediaBinItem(id, MediaSettingsPatch(loop: $0)) }
            ))
            Picker("Playback", selection: Binding(
                get: { item.settings.background },
                set: { engine.updateMediaBinItem(id, MediaSettingsPatch(background: $0)) }
            )) {
                ForEach(MediaBackgroundMode.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        }
        Divider()
        if !engine.bin.playlists.isEmpty {
            Menu("Add to playlist") {
                ForEach(engine.bin.playlists) { playlist in
                    Button(playlist.name) { _ = try? engine.mediaLibrary.addToPlaylist(itemID: id, playlistID: playlist.id) }
                }
            }
        }
        if let playlistID {
            Button("Remove from this playlist") { try? engine.mediaLibrary.removeFromPlaylist(itemID: id, playlistID: playlistID) }
        }
        if !engine.bin.folders.isEmpty {
            Menu("Move to folder") {
                Button("No folder") { _ = try? engine.mediaLibrary.move(itemID: id, folderID: nil) }
                ForEach(engine.bin.folders) { folder in
                    Button(folder.name) { _ = try? engine.mediaLibrary.move(itemID: id, folderID: folder.id) }
                }
            }
        }
        Button("Rename…") { rename() }
        Button("Remove from Media Bin", role: .destructive) { engine.removeFromMediaBin(id) }
    }

    private func rename() {
        let alert = NSAlert()
        alert.messageText = "Rename media"
        let field = NSTextField(string: item.name)
        field.frame = NSRect(x: 0, y: 0, width: 260, height: 24)
        alert.accessoryView = field
        alert.addButton(withTitle: "Rename")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn { engine.renameMediaBinItem(item.id, to: field.stringValue) }
    }
}
