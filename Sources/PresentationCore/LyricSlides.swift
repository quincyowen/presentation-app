import Foundation

// Written by the PC worker (pa11-swift-lyric-slides-group).
public enum LyricSlides {
    public static func group(_ lines: [String], linesPerSlide: Int, blankLinesBreak: Bool) -> [[String]] {
        var slides: [[String]] = []
        var currentSlide: [String] = []
        let size = max(1, linesPerSlide)
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            if trimmedLine.isEmpty {
                if blankLinesBreak && !currentSlide.isEmpty {
                    slides.append(currentSlide)
                    currentSlide = []
                }
            } else {
                currentSlide.append(line)
                if currentSlide.count == size {
                    slides.append(currentSlide)
                    currentSlide = []
                }
            }
        }
        
        if !currentSlide.isEmpty {
            slides.append(currentSlide)
        }
        
        return slides
    }
}
