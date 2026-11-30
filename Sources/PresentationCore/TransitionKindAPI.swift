import Foundation

extension TransitionKind {
    public init(apiValue: String?) {
        guard let trimmedValue = apiValue?.trimmingCharacters(in: .whitespaces).lowercased() else {
            self = .cut
            return
        }
        
        switch trimmedValue {
        case "dissolve", "fade", "crossfade":
            self = .dissolve
        case "wipe":
            self = .wipe
        case "cut":
            self = .cut
        default:
            self = .cut
        }
    }
}
