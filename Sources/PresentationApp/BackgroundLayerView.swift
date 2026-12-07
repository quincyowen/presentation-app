import AppKit
import PresentationCore
import SwiftUI

/// The Background / Media layer on the Show screen: what is live, a bin of choices, one click to go live.
struct BackgroundLayerView: View {
    @ObservedObject var engine: Engine
    @State private var thumbnails: [String: NSImage] = [:]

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
                Text("Click a background to put it live")
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
                    if !tiles.contains(where: { $0.kind == .image || $0.kind == .video }) {
                        VStack(spacing: 6) {
                            Text("No images or videos yet.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Button("Import media…") { importMedia() }
                                .buttonStyle(.bordered)
                        }
                        .frame(width: 180, height: 104)
                        .background(Color.white.opacity(0.04))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.35))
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

    private func importMedia() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.message = "Choose images or videos for the background."
        if panel.runModal() == .OK {
            engine.importMedia(urls: panel.urls)
        }
    }
}
