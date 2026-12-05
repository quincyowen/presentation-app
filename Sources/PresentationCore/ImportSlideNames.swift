import Foundation

// Written by the Mac worker (pa17b-swift-import-slide-names).
public enum ImportSlideNames {
    public static func names(titles: [String?], prefix: String) -> [String] {
        let trimmedPrefix = prefix.trimmingCharacters(in: .whitespaces)
        let effectivePrefix = trimmedPrefix.isEmpty ? "Slide" : trimmedPrefix
        
        return titles.enumerated().map { index, title in
            let trimmedTitle = title?.trimmingCharacters(in: .whitespaces) ?? ""
            
            if trimmedTitle.isEmpty {
                return "\(effectivePrefix) \(index + 1)"
            } else {
                let processedTitle = trimmedTitle.count > 40 ? 
                    String(trimmedTitle.prefix(39)) + "…" : 
                    trimmedTitle
                return "\(effectivePrefix) \(index + 1) - \(processedTitle)"
            }
        }
    }
}
