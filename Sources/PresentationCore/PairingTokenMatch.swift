import Foundation

// Written by the PC worker (pa11-swift-pairing-token-matches).
public enum PairingTokenMatch {
    public static func matches(_ a: String?, _ b: String?) -> Bool {
        guard let a = a, let b = b, !a.isEmpty else {
            return false
        }
        
        if a.utf8.count != b.utf8.count {
            return false
        }
        
        var difference: UInt8 = 0
        for (left, right) in zip(a.utf8, b.utf8) {
            difference |= left ^ right
        }
        
        return difference == 0
    }
}
