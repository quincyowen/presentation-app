import Foundation

// Written by the Mac worker (pa17b-swift-verse-number-style).
public enum VerseNumberStyle {
    public static func superscript(_ n: Int) -> String {
        if n < 0 {
            return ""
        }
        
        let digits = Array("⁰¹²³⁴⁵⁶⁷⁸⁹")
        return String(n).compactMap { $0.wholeNumberValue }.map { String(digits[$0]) }.joined()
    }

    public static func line(number: Int, text: String, style: String) -> String {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let s = style.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        if s == "superscript" {
            return superscript(number) + t
        } else if s == "bracket" {
            return "[\(number)] \(t)"
        } else if s == "plain" {
            return "\(number) \(t)"
        } else {
            return t
        }
    }
}
