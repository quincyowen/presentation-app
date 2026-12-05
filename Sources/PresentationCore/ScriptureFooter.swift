import Foundation

// Written by the Mac worker (pa17b-swift-scripture-footer).
public enum ScriptureFooter {
    public static func text(book: String, chapter: Int, verseStart: Int, verseEnd: Int, translation: String) -> String {
        let b = book.trimmingCharacters(in: .whitespacesAndNewlines)
        if b.isEmpty {
            return ""
        }
        
        var ref = b
        if chapter >= 1 {
            ref += " \(chapter)"
            if verseStart >= 1 {
                ref += ":\(verseStart)"
                if verseEnd > verseStart {
                    ref += "–\(verseEnd)"
                }
            }
        }
        
        let t = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty {
            ref += " (\(t))"
        }
        
        return ref
    }
}
