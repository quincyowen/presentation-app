import Foundation

// Written by the PC worker (pa7-swift-alpha-mode-api).
extension AlphaMode {
    public init(apiValue: String?) {
        let trimmedValue = (apiValue ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        if trimmedValue == "premultiplied" || trimmedValue == "pre" {
            self = .premultiplied
        } else {
            self = .straight
        }
    }
}
