import Foundation

// Written by the Mac worker (pa13-swift-handoff-timers).
public struct HandoffTimers: Equatable {
    public private(set) var lostSince: [String: Double] = [:]
    public private(set) var backSince: [String: Double] = [:]
    public private(set) var lastHandoff: [String: Double] = [:]

    public init() {}

    public mutating func noteLost(_ id: String, at time: Double) {
        if lostSince[id] == nil {
            lostSince[id] = time
        }
        backSince[id] = nil
    }

    public mutating func noteBack(_ id: String, at time: Double) {
        if backSince[id] == nil {
            backSince[id] = time
        }
        lostSince[id] = nil
    }

    public mutating func noteHandoff(_ id: String, at time: Double) {
        lastHandoff[id] = time
    }

    public mutating func noteRestored(_ id: String) {
        lostSince[id] = nil
        backSince[id] = nil
    }

    public func readyToHandOff(_ id: String, now: Double, grace: Double, cooldown: Double = 10) -> Bool {
        guard let since = lostSince[id] else {
            return false
        }
        return HandoffTiming.shouldHandOff(lostSince: since, now: now, grace: grace) && 
               HandoffTiming.canHandOff(lastHandoff: lastHandoff[id], now: now, cooldown: cooldown)
    }

    public func readyToRestore(_ id: String, now: Double, stableSeconds: Double) -> Bool {
        return HandoffTiming.shouldRestore(backSince: backSince[id], now: now, stableSeconds: stableSeconds)
    }
}
