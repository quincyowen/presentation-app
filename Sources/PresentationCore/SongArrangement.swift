import Foundation

public struct SongSectionBlock: Equatable, Identifiable {
    public var id: Int
    public var label: String
    public var body: String

    public init(id: Int, label: String, body: String) {
        self.id = id
        self.label = label
        self.body = body
    }
}

public enum SongArrangement {
    public static func sections(from lyrics: String) -> [SongSectionBlock] {
        var blocks: [SongSectionBlock] = []
        var label = "Lyrics"
        var lines: [String] = []
        func flush() {
            let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty && blocks.isEmpty { return }
            blocks.append(SongSectionBlock(id: blocks.count, label: label, body: text))
            lines = []
        }
        for raw in lyrics.replacingOccurrences(of: "\r\n", with: "\n").split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw)
            if isLabel(line) {
                flush()
                label = SectionLabel.display(line)
            } else {
                lines.append(line)
            }
        }
        flush()
        return blocks.enumerated().map { SongSectionBlock(id: $0.offset, label: $0.element.label, body: $0.element.body) }
    }

    public static func lyrics(from sections: [SongSectionBlock]) -> String {
        sections.map { block in
            let body = block.body.trimmingCharacters(in: .whitespacesAndNewlines)
            return body.isEmpty ? block.label : "\(block.label)\n\(body)"
        }.joined(separator: "\n\n")
    }

    public static func move(_ sections: [SongSectionBlock], from: Int, to: Int) -> [SongSectionBlock] {
        guard sections.indices.contains(from), sections.indices.contains(to), from != to else { return sections }
        var next = sections
        let block = next.remove(at: from)
        next.insert(block, at: to)
        return renumber(next)
    }

    public static func move(_ sections: [SongSectionBlock], fromOffsets: IndexSet, toOffset: Int) -> [SongSectionBlock] {
        var next = sections
        let moving = fromOffsets.sorted().compactMap { sections.indices.contains($0) ? sections[$0] : nil }
        guard !moving.isEmpty else { return sections }
        next = next.enumerated().filter { !fromOffsets.contains($0.offset) }.map(\.element)
        let insertion = min(max(0, toOffset - fromOffsets.filter { $0 < toOffset }.count), next.count)
        next.insert(contentsOf: moving, at: insertion)
        return renumber(next)
    }

    private static func renumber(_ sections: [SongSectionBlock]) -> [SongSectionBlock] {
        sections.enumerated().map { SongSectionBlock(id: $0.offset, label: $0.element.label, body: $0.element.body) }
    }

    public static func preview(lyrics: String, rules: LyricRules = LyricRules()) -> [LyricSlide] {
        LyricImporter.slides(from: lyrics, rules: rules)
    }

    public static func ccli(_ text: String) -> String? {
        let digits = text.filter(\.isNumber)
        return digits.isEmpty ? nil : digits
    }

    private static func isLabel(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.count < 32 else { return false }
        let shown = SectionLabel.display(trimmed)
        let known = ["Verse 1", "Verse 2", "Verse 3", "Verse 4", "Verse 5", "Chorus", "Bridge", "Refrain", "Pre-Chorus", "Intro", "Tag", "Outro", "Ending"]
        return known.contains(shown)
    }
}
