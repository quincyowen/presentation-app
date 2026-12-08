import Foundation

public struct ImportedSong: Equatable {
    public var title: String
    public var author: String
    public var ccli: String
    /// Reflow text: "[Group]" lines, a blank line between slides, punctuation removed.
    public var lyrics: String
    public var slideCount: Int
}

public enum SongFileImportError: LocalizedError {
    case unsupported(String)
    case empty(String)
    public var errorDescription: String? {
        switch self {
        case .unsupported(let name): return "\(name) is not a song file this app reads."
        case .empty(let name): return "\(name) has no words to import."
        }
    }
}

/// Song files in: ProPresenter 7 (.pro), ProPresenter 6 (.pro6), ChordPro, OpenLyrics, SongSelect text and plain
/// text. Our own readers, written after studying how Churchfront Screens (Apache 2.0) reads these formats. Slide breaks come from the file (each
/// ProPresenter or OpenLyrics slide, each stanza of plain text), as Churchfront Screens makes them.
public enum SongFileImport {
    public static let extensions = ["pro", "pro6", "cho", "chordpro", "chopro", "crd", "pro7chordpro", "txt", "text", "lyrics", "xml", "openlyrics", "usr"]

    public static func importFile(_ url: URL) throws -> ImportedSong {
        guard let data = try? Data(contentsOf: url) else { throw SongFileImportError.unsupported(url.lastPathComponent) }
        guard let doc = SongReaders.read(data, fileName: url.lastPathComponent) else {
            throw SongFileImportError.unsupported(url.lastPathComponent)
        }
        return try song(from: doc, file: url.lastPathComponent)
    }

    /// Pasted or plain text (SongSelect and ChordPro text included).
    public static func importText(_ text: String, title: String) throws -> ImportedSong {
        let doc = ChordProReader.looksLikeChordPro(text) ? ChordProReader.read(text, title: title) : PlainSongReader.read(text, title: title)
        return try song(from: doc, file: title)
    }

    public static func song(from doc: SongDocument, file: String) throws -> ImportedSong {
        var slides: [LyricSlide] = []
        for group in doc.groups {
            for slide in group.slides {
                let lines = slide.map { LyricPunctuation.strip($0) }.filter { !$0.isEmpty }
                if !lines.isEmpty { slides.append(LyricSlide(section: group.name, lines: lines)) }
            }
        }
        guard !slides.isEmpty else { throw SongFileImportError.empty(file) }
        return ImportedSong(
            title: doc.title.trimmingCharacters(in: .whitespacesAndNewlines),
            author: doc.author,
            ccli: doc.ccli,
            lyrics: Reflow.text(from: slides),
            slideCount: slides.count
        )
    }
}
