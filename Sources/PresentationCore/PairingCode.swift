import Foundation

// Written by the PC worker (pa11-swift-pairing-code).
public enum PairingCode {
    public static func make(from bytes: [UInt8]) -> String {
        guard bytes.count >= 4 else { return "" }
        let number = bytes.prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        let code = number % 1_000_000
        return String(format: "%06d", code)
    }

    public static func display(_ code: String) -> String {
        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedCode.count == 6 && trimmedCode.allSatisfy({ $0.isASCII && $0.isNumber }) {
            let prefix = String(trimmedCode.prefix(3))
            let suffix = String(trimmedCode.suffix(3))
            return "\(prefix) \(suffix)"
        }
        return trimmedCode
    }
}
