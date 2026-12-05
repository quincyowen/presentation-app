import PresentationCore
import SwiftUI

struct SongEditorSheet: View {
    @ObservedObject var engine: Engine
    @State private var songID = ""
    @State private var title = ""
    @State private var author = ""
    @State private var ccli = ""
    @State private var sections: [SongSectionBlock] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Song").font(.title2.weight(.semibold))
            Picker("Song", selection: $songID) {
                Text("New song").tag("")
                ForEach(engine.catalog.songs) { song in
                    Text(song.title).tag(song.id)
                }
            }
            .onChange(of: songID) { _, _ in load() }
            TextField("Title", text: $title)
            TextField("Author", text: $author)
            TextField("CCLI number", text: $ccli)
                .accessibilityLabel("CCLI number")
            Text("Arrangement").font(.headline)
            ForEach(sections) { section in
                HStack {
                    Text(section.label).frame(width: 90, alignment: .leading)
                    Text(section.body).lineLimit(2).foregroundStyle(.secondary)
                    Spacer()
                    Button("Up") { move(section.id, by: -1) }
                    Button("Down") { move(section.id, by: 1) }
                }
            }
            Text("Slide breaks").font(.headline)
            let slides = SongArrangement.preview(lyrics: SongArrangement.lyrics(from: sections))
            if slides.isEmpty {
                Text("No slides yet.").foregroundStyle(.secondary)
            } else {
                ForEach(Array(slides.enumerated()), id: \.offset) { _, slide in
                    Text("\(slide.section): \(slide.lines.joined(separator: " / "))")
                        .font(.caption)
                }
            }
            Button("Save") {
                _ = engine.saveSong(existingID: songID.isEmpty ? nil : songID, title: title, author: author, lyrics: SongArrangement.lyrics(from: sections), ccli: ccli)
            }
        }
        .padding(24)
        .frame(minWidth: 520, minHeight: 420)
        .onAppear { load() }
    }

    private func load() {
        guard let song = engine.catalog.songs.first(where: { $0.id == songID }) else {
            sections = []
            return
        }
        title = song.title
        author = song.author
        ccli = song.ccli ?? ""
        sections = SongArrangement.sections(from: song.lyrics)
    }

    private func move(_ id: Int, by delta: Int) {
        guard let index = sections.firstIndex(where: { $0.id == id }) else { return }
        let target = index + delta
        guard sections.indices.contains(target) else { return }
        sections = SongArrangement.move(sections, from: index, to: target)
    }
}
