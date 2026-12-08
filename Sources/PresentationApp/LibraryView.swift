import AppKit
import PresentationCore
import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @ObservedObject var engine: Engine
    @State private var query = ""
    @State private var selectedID: String?
    @State private var title = ""
    @State private var author = ""
    @State private var lyrics = ""
    @State private var confirmDelete = false
    @State private var reflow = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            songList
            editor
            orderColumn
        }
        .padding(12)
        .background(BoothPalette.canvas)
        .alert("Delete this song?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { deleteSelected() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\(title) will leave the library and the service order.")
        }
    }

    private var songs: [CatalogSong] { engine.catalog.search(query) }

    private var songList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Library")
                .font(.headline)
            TextField("Search titles or lyrics", text: $query)
                .textFieldStyle(.roundedBorder)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(songs) { song in
                        Button {
                            select(song)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(song.title).font(.subheadline.weight(.semibold))
                                Text(song.author.isEmpty ? "No author" : song.author)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(song.id == selectedID ? Color.white.opacity(0.12) : Color.white.opacity(0.04))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Button("New song") { newSong() }
                .buttonStyle(.bordered)
            Button("Import songs…") { pickSongs() }
                .buttonStyle(.bordered)
                .help("ProPresenter 6/7, ChordPro, OpenLyrics, SongSelect or plain text. Slide breaks are added and punctuation is removed.")
            Text("Media Bin")
                .font(.headline)
                .padding(.top, 8)
            Text("\(engine.bin.items.count) files · video and audio stay muted")
                .font(.caption2)
                .foregroundStyle(.secondary)
            ForEach(engine.bin.items.prefix(4)) { asset in
                Text("\(asset.name) · \(asset.kind.title)")
                    .font(.caption)
                    .lineLimit(1)
            }
            Button("Add media") { pickMedia() }
                .buttonStyle(.bordered)
            Button("Import logo") { pickLogo() }
                .buttonStyle(.bordered)
            Text("Folders, playlists, and logo looks are on the Media tab.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(width: 280)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Song")
                .font(.headline)
            TextField("Title", text: $title)
                .textFieldStyle(.roundedBorder)
            TextField("Author", text: $author)
                .textFieldStyle(.roundedBorder)
            HStack {
                Text(reflow
                     ? "Reflow: [Group] lines name groups. A blank line or --- starts a new slide."
                     : "Paste lyrics with section labels such as Verse 1, Chorus, and Bridge. Slides break at two lines.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if !reflow {
                    Button("Reflow") { startReflow() }
                        .help("Show every slide break in the text so you can move them, like ProPresenter Reflow.")
                }
            }
            TextEditor(text: $lyrics)
                .font(.system(.body, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(Color.black.opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            slideSummary
            HStack {
                Button("Save") { save() }
                    .buttonStyle(.borderedProminent)
                Button("Add to service") { addToService() }
                    .buttonStyle(.bordered)
                Spacer()
                Button("Delete") { confirmDelete = true }
                    .disabled(selectedID == nil)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var slideSummary: some View {
        let slides = reflow ? Reflow.slides(lyrics) : LyricImporter.slides(from: lyrics)
        return VStack(alignment: .leading, spacing: 4) {
            Text("\(slides.count) slide\(slides.count == 1 ? "" : "s")")
                .font(.caption.weight(.semibold))
            if !slides.isEmpty {
                let labels = uniqueLabels(slides)
                Text(labels.joined(separator: "  ·  "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }

    private var orderColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Sunday order")
                .font(.headline)
            Text(engine.catalog.serviceTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(engine.catalog.order) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.subheadline.weight(.semibold))
                                Text(BoothBuilder.kindTitle(item.kind))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if item.kind == "song" {
                                Button("Remove") { engine.removeFromService(id: item.id) }
                                    .buttonStyle(.borderless)
                                    .font(.caption)
                            }
                        }
                        .padding(8)
                        .background(Color.white.opacity(0.04))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            Text("Welcome and the announcement stay in the order. Songs can be added again if you sing them twice.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(width: 280)
        .background(BoothPalette.panel)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func uniqueLabels(_ slides: [LyricSlide]) -> [String] {
        var seen: [String] = []
        for slide in slides where !seen.contains(slide.section) {
            seen.append(slide.section)
        }
        return seen
    }

    private func select(_ song: CatalogSong) {
        selectedID = song.id
        title = song.title
        author = song.author
        lyrics = song.lyrics
        reflow = song.usesReflow
    }

    private func startReflow() {
        let current = CatalogSong(id: selectedID ?? "", title: title, author: author, lyrics: lyrics)
        lyrics = Reflow.text(from: current.slides())
        reflow = true
    }

    private func pickSongs() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = SongFileImport.extensions.compactMap { UTType(filenameExtension: $0) }
        panel.message = "Choose song files to import."
        panel.begin { response in
            guard response == .OK else { return }
            if let id = engine.importSongFiles(urls: panel.urls), let song = engine.catalog.songs.first(where: { $0.id == id }) {
                select(song)
            }
        }
    }

    private func newSong() {
        selectedID = nil
        title = ""
        author = ""
        lyrics = "Verse 1\n\nChorus\n\nBridge\n"
        reflow = false
        query = ""
    }

    private func save() {
        let id = engine.saveSong(existingID: selectedID, title: title, author: author, lyrics: lyrics, reflow: reflow)
        if let id { selectedID = id }
    }

    private func addToService() {
        let id = engine.saveSong(existingID: selectedID, title: title, author: author, lyrics: lyrics)
        guard let id else { return }
        selectedID = id
        engine.addSongToService(id: id)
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

    private func deleteSelected() {
        guard let selectedID else { return }
        engine.deleteSong(id: selectedID)
        self.selectedID = nil
        title = ""
        author = ""
        lyrics = ""
    }
}
