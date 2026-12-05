import Foundation

// Written by the PC worker (pa11-swift-pairing-token).
public enum PairingToken {
    public static func make(from bytes: [UInt8]) -> String? {
        guard bytes.count == 32 else {
            return nil
        }
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    public static func isWellFormed(_ text: String?) -> Bool {
        guard let text = text, text.count == 64 else {
            return false
        }
        return text.allSatisfy { $0.isLowercase && ("0"..."9" ~= $0 || "a"..."f" ~= $0) }
    }
}
