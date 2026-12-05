import Foundation

// Written by the Mac worker (pa14-swift-verse-splitter).
public struct VerseText: Equatable {
    public var number: Int
    public var text: String

    public init(number: Int, text: String) {
        self.number = number
        self.text = text
    }
}

public enum VerseSplitter {
    public static func slides(_ verses: [VerseText], maxChars: Int) -> [String] {
        var slides: [String] = []
        var current = ""
        
        for verse in verses {
            let text = verse.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty {
                continue
            }
            
            let piece = "\(verse.number) \(text)"
            
            if current.isEmpty {
                current = piece
            } else if current.count + 1 + piece.count <= maxChars {
                current += " " + piece
            } else {
                slides.append(current)
                current = piece
            }
        }
        
        if !current.isEmpty {
            slides.append(current)
        }
        
        return slides
    }
}
