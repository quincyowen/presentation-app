import Foundation

// Written by the Mac worker (pa17b-swift-section-name-parse).
public enum SectionNameParse {
    public static func standardName(_ text: String) -> String? {
        // Rule 1: trim whitespace and newlines, lowercase, replace - and _ with space, then split on spaces
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowercased = s.lowercased()
        let replaced = lowercased.replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "_", with: " ")
        let pieces = replaced.split(separator: " ").map(String.init)
        
        // Handle empty case
        guard !pieces.isEmpty else {
            return nil
        }
        
        // Rule 2: find the number
        var wordPieces = pieces
        var number: String?
        
        // Check if last piece is all digits
        let lastPiece = pieces.last!
        if !lastPiece.isEmpty && lastPiece.allSatisfy({ $0.isASCII && $0.isNumber }) {
            number = lastPiece
            wordPieces.removeLast()
        } else {
            // Check for letter followed by digits in one piece (like "v1", "c2")
            if pieces.count == 1, pieces[0].count >= 2, 
               pieces[0].first!.isLetter,
               pieces[0].dropFirst().allSatisfy({ $0.isASCII && $0.isNumber }) {
                let piece = pieces[0]
                let letter = String(piece.first!)
                let digits = String(piece.dropFirst())
                wordPieces = [letter]
                number = digits
            }
        }
        
        // Join remaining pieces to form the word
        let word = wordPieces.joined()
        
        // Rule 3: map words to standard names
        let standardWord: String?
        switch word {
        case "v", "verse":
            standardWord = "Verse"
        case "c", "chorus":
            standardWord = "Chorus"
        case "b", "bridge":
            standardWord = "Bridge"
        case "prechorus", "pc":
            standardWord = "Pre-Chorus"
        case "intro", "i":
            standardWord = "Intro"
        case "outro", "o", "ending":
            standardWord = "Outro"
        case "tag":
            standardWord = "Tag"
        default:
            standardWord = nil
        }
        
        // Rule 4: return result with number if applicable
        guard let standard = standardWord else {
            return nil
        }
        
        if let num = number {
            return "\(standard) \(num)"
        } else {
            return standard
        }
    }
}
