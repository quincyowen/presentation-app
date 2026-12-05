import Foundation

// Written by the Mac worker (pa16-swift-translation-picker).
public struct TranslationChoice: Equatable {
    public var id: String
    public var abbreviation: String
    public var name: String
    public var isDownloaded: Bool

    public init(id: String, abbreviation: String, name: String, isDownloaded: Bool) {
        self.id = id
        self.abbreviation = abbreviation
        self.name = name
        self.isDownloaded = isDownloaded
    }
}

public enum TranslationPicker {
    private static func rank(_ abbreviation: String, _ preferred: [String]) -> Int {
        return preferred.firstIndex { $0.lowercased() == abbreviation.lowercased() } ?? Int.max
    }

    public static func rows(_ choices: [TranslationChoice], preferred: [String], search: String) -> [TranslationChoice] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        return choices
            .filter { q.isEmpty || $0.abbreviation.lowercased().contains(q) || $0.name.lowercased().contains(q) }
            .sorted { a, b in
                let rankA = rank(a.abbreviation, preferred)
                let rankB = rank(b.abbreviation, preferred)
                
                if rankA != rankB {
                    return rankA < rankB
                }
                
                if a.isDownloaded != b.isDownloaded {
                    return a.isDownloaded && !b.isDownloaded
                }
                
                if a.abbreviation.lowercased() != b.abbreviation.lowercased() {
                    return a.abbreviation.lowercased() < b.abbreviation.lowercased()
                }
                
                return a.id < b.id
            }
    }

    public static func defaultID(_ choices: [TranslationChoice], preferred: [String]) -> String? {
        // First check preferred translations for downloaded choices
        for abbreviation in preferred {
            if let choice = choices.first(where: { 
                $0.isDownloaded && $0.abbreviation.lowercased() == abbreviation.lowercased() 
            }) {
                return choice.id
            }
        }
        
        // If no preferred translation is downloaded, find the first downloaded choice with smallest abbreviation
        let downloadedChoices = choices.filter { $0.isDownloaded }
        if downloadedChoices.isEmpty {
            return nil
        }
        
        return downloadedChoices.min { a, b in
            a.abbreviation.lowercased() < b.abbreviation.lowercased()
        }?.id
    }
}
