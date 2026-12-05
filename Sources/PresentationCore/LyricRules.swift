import Foundation

/// Lyric formatting rules read from a rules file (for example two lines per slide).
public struct LyricRules: Equatable {
    public var linesPerSlide: Int
    /// 0 means never wrap long lines.
    public var maxLineLength: Int
    /// none, upper, lower or sentence.
    public var textStyle: String
    public var stripChords: Bool
    public var blankLinesBreakSlides: Bool

    public init(linesPerSlide: Int = 2, maxLineLength: Int = 0, textStyle: String = "none", stripChords: Bool = true, blankLinesBreakSlides: Bool = true) {
        self.linesPerSlide = linesPerSlide
        self.maxLineLength = maxLineLength
        self.textStyle = textStyle
        self.stripChords = stripChords
        self.blankLinesBreakSlides = blankLinesBreakSlides
    }
}
