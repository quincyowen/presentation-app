import Foundation

// Written by the Mac worker (pa14-swift-stage-current-next).
public struct StagePair: Equatable {
    public var current: String
    public var next: String

    public init(current: String, next: String) {
        self.current = current
        self.next = next
    }
}

public enum StageCurrentNext {
    private static func clean(_ text: String) -> String {
        return text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: " / ")
    }
    
    public static func pair(slides: [String], index: Int) -> StagePair {
        if index < 0 {
            let firstSlide = slides.first.map(clean) ?? ""
            return StagePair(current: "", next: firstSlide)
        } else if index >= slides.count {
            return StagePair(current: "", next: "")
        } else {
            let current = clean(slides[index])
            let next = (index + 1 < slides.count) ? clean(slides[index + 1]) : ""
            return StagePair(current: current, next: next)
        }
    }
}
