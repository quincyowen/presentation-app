import AppKit
import PresentationCore
import SwiftUI
import UniformTypeIdentifiers

/// The Background / Media layer on the Show screen: what is live, a bin of choices, one click to go live.
struct BackgroundLayerView: View {
    @ObservedObject var engine: Engine
    @State private var thumbnails: [String: NSImage] = [:]
    @State private var dropTargeted = false

    var body: some View {
        let state = engine.backgroundLayerState()
        let tiles = engine.backgroundLayerTiles()
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text("BACKGROUND / MEDIA LAYER")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(BoothPalette.amber)
                Text(BackgroundLayerPanel.liveLabel(state))
                    .font(.headline)
                    .foregroundStyle(.white)
                    .accessibilityLabel(BackgroundLayerPanel.liveLabel(state))
                if state.cleared {
                    Text("Cleared")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.red.opacity(0.35))
                        .clipShape(Capsule())
                }
                Spacer()
                Text("Click to go live. Drop images or videos here.")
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
                        Button { engine.chooseBackgroundTile(tile.id) } label: {
                            tileView(tile)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(tile.kindLabel) background \(tile.title)\(tile.isLive ? ", live" : "")")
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

    private func loadThumbnails(_ tiles: [BackgroundChoiceTile]) {
        for tile in tiles {
            guard let path = tile.thumbnailPath, thumbnails[path] == nil else { continue }
            if let image = NSImage(contentsOfFile: path) { thumbnails[path] = image }
        }
    }

    private func tileView(_ tile: BackgroundChoiceTile) -> some View {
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
            let count = engine.importBackgroundMedia(urls: urls)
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
            engine.importBackgroundMedia(urls: panel.urls)
        }
    }
}
