import Foundation

// Written by the PC worker (pa11-swift-handoff-timing).
public enum HandoffTiming {
    public static func shouldHandOff(lostSince: Double, now: Double, grace: Double) -> Bool {
        return now - lostSince >= max(0, grace)
    }

    public static func canHandOff(lastHandoff: Double?, now: Double, cooldown: Double = 10) -> Bool {
        guard let last = lastHandoff else { return true }
        return now - last >= cooldown
    }

    public static func shouldRestore(backSince: Double?, now: Double, stableSeconds: Double) -> Bool {
        guard let back = backSince else { return false }
        return now - back >= max(0, stableSeconds)
    }
}
