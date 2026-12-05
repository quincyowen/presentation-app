import Foundation

// Written by the PC worker (pa11-swift-pairing-expiry).
public enum PairingExpiry {
    public static func isValid(issuedAt: Double, now: Double, lifetime: Double = 300) -> Bool {
        return now >= issuedAt && now - issuedAt < lifetime
    }

    public static func secondsLeft(issuedAt: Double, now: Double, lifetime: Double = 300) -> Int {
        return max(0, Int((issuedAt + lifetime - now).rounded(.up)))
    }
}
