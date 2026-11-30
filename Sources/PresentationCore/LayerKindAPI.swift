import Foundation

// Stub for the PC worker: replace the body of init?(apiName:). The API is final.
extension LayerKind {
    public init?(apiName: String) {
        let cleanedName = apiName.replacingOccurrences(of: " ", with: "")
                                 .replacingOccurrences(of: "-", with: "")
                                 .replacingOccurrences(of: "_", with: "")
                                 .lowercased()
        
        for case let kind in LayerKind.allCases {
            if kind.rawValue.lowercased() == cleanedName {
                self = kind
                return
            }
        }
        
        return nil
    }
}
