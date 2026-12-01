import Foundation

// Written by the PC worker (pa9-swift-section-match).
public enum SectionMatch {
    public static func firstIndex(of name: String, in sections: [String]) -> Int? {
        let want = name.trimmingCharacters(in: .whitespaces).lowercased()
        guard !want.isEmpty else { return nil }
        
        for (index, section) in sections.enumerated() {
            let trimmedSection = section.trimmingCharacters(in: .whitespaces).lowercased()
            if trimmedSection == want {
                return index
            }
        }
        
        return nil
    }
}
