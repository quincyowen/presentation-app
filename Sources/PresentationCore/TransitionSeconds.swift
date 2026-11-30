import Foundation

// Written by the PC worker (pa6-swift-transition-seconds).
public enum TransitionSeconds {
    public static func clean(_ value: Double?) -> Double {
        guard let value = value, !value.isNaN, value.isFinite, value >= 0 else {
            return 0
        }
        return min(value, 10)
    }
}
