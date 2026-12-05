import Foundation

// Written by the Mac worker (pa13-swift-lyric-section-cards).
public struct LyricCard: Equatable {
    public var label: String
    public var lines: [String]
    public var isFirstInSection: Bool

    public init(label: String, lines: [String], isFirstInSection: Bool) {
        self.label = label
        self.lines = lines
        self.isFirstInSection = isFirstInSection
    }
}

public enum LyricSectionCards {
    public static func cards(sections: [LyricSection], linesPerSlide: Int, blankLinesBreak: Bool) -> [LyricCard] {
        var cards: [LyricCard] = []
        for section in sections {
            let groups = LyricSlides.group(section.lines, linesPerSlide: linesPerSlide, blankLinesBreak: blankLinesBreak)
            for (index, group) in groups.enumerated() {
                cards.append(LyricCard(label: section.label, lines: group, isFirstInSection: index == 0))
            }
        }
        return cards
    }
}
