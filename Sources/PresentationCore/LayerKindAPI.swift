import Foundation

extension LayerKind {
    public init?(apiName: String) {
        let cleanedName = apiName.replacingOccurrences(of: " ", with: "")
                                 .replacingOccurrences(of: "-", with: "")
                                 .replacingOccurrences(of: "_", with: "")
                                 .lowercased()

        for kind in LayerKind.allCases {
            if kind.rawValue.lowercased() == cleanedName {
                self = kind
                return
            }
        }

        return nil
    }
}
