import Foundation

// Written by the Mac worker (pa14-swift-slide-break-overrides).
public enum SlideBreakOverrides {
    public static func slides(lines: [String], linesPerSlide: Int, breaks: [Int]) -> [[String]] {
        let per = max(linesPerSlide, 1)
        var slides: [[String]] = []
        var current: [String] = []
        
        for (i, line) in lines.enumerated() {
            if !current.isEmpty && (current.count == per || breaks.contains(i)) {
                slides.append(current)
                current = []
            }
            current.append(line)
        }
        
        if !current.isEmpty {
            slides.append(current)
        }
        
        return slides
    }
}
