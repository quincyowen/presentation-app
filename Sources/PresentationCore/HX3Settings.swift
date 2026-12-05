import Foundation

/// Encode settings for an NDI HX3 output. Used only when the SDK can encode HX3.
public struct HX3Settings: Equatable {
    public var bitrateMbps: Int
    public var quality: String

    public init(bitrateMbps: Int = 20, quality: String = "high") {
        self.bitrateMbps = min(80, max(4, bitrateMbps))
        let folded = quality.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.quality = ["low", "medium", "high"].contains(folded) ? folded : "high"
    }

    public static let standard = HX3Settings()
}

public enum HX3Gate {
    public enum Decision: Equatable {
        case use(HX3Settings)
        case fallback(String)
    }

    public static func decide(sdkAvailable: Bool, status: String, settings: HX3Settings = .standard) -> Decision {
        if sdkAvailable { return .use(settings) }
        let note = status.trimmingCharacters(in: .whitespacesAndNewlines)
        if note.isEmpty {
            return .fallback("NDI HX3 is not available in this SDK. Full NDI is still available.")
        }
        return .fallback("\(note) Full NDI is still available.")
    }
}
