import Foundation

// Written by the Mac worker (pa16-swift-streamdeck-label).
public enum StreamDeckLabel {
    public static func text(_ title: String, maxCharsPerLine: Int, maxLines: Int) -> String {
        let maxC = max(maxCharsPerLine, 1)
        let maxL = max(maxLines, 1)
        
        // Split words on spaces, tabs and newlines
        let words = title.split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "\n" }).map { String($0) }
        
        // Handle empty input
        if words.isEmpty {
            return ""
        }
        
        var lines: [String] = []
        var currentLine = ""
        
        for word in words {
            // If current line is empty, start with this word
            if currentLine.isEmpty {
                currentLine = word
            } else {
                // If adding the word would exceed maxC, close the current line and start a new one
                if currentLine.count + 1 + word.count <= maxC {
                    currentLine += " " + word
                } else {
                    lines.append(currentLine)
                    currentLine = word
                }
            }
            
            // Handle words that are longer than maxC characters
            if word.count > maxC {
                var w = word
                while w.count > maxC {
                    lines.append(String(w.prefix(maxC)))
                    w = String(w.dropFirst(maxC))
                }
                currentLine = w
            }
        }
        
        // Add the last line if it's not empty
        if !currentLine.isEmpty {
            lines.append(currentLine)
        }
        
        // If we have more lines than maxL, truncate and add ellipsis
        if lines.count > maxL {
            lines = Array(lines.prefix(maxL))
            lines[maxL - 1] = String(lines[maxL - 1].prefix(maxC - 1)) + "…"
        }
        
        return lines.joined(separator: "\n")
    }
}
