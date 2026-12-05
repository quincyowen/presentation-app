import Foundation

// Written by the PC worker (pa11-swift-pairing-attempts).
public struct PairingAttempts: Equatable {
    public var failures: Int
    public var lockedUntil: Double?

    public init(failures: Int = 0, lockedUntil: Double? = nil) {
        self.failures = failures
        self.lockedUntil = lockedUntil
    }

    public func recordingFailure(at now: Double) -> PairingAttempts {
        var newAttempts = self
        newAttempts.failures += 1
        
        if newAttempts.failures >= 5 {
            let seconds = min(30 * Int(pow(2.0, Double(newAttempts.failures - 5))), 600)
            newAttempts.lockedUntil = now + Double(seconds)
        }
        
        return newAttempts
    }

    public func recordingSuccess() -> PairingAttempts {
        return PairingAttempts(failures: 0, lockedUntil: nil)
    }

    public func isLocked(at now: Double) -> Bool {
        if let lockedUntil = lockedUntil {
            return now < lockedUntil
        }
        return false
    }
}
