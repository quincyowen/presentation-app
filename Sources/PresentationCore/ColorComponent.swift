import Foundation

// Written by the PC worker (pa9-swift-color-component).
public enum ColorComponent {
    public static func clean(_ value: Double?, fallback: Double) -> Double {
        guard let value = value, !value.isNaN, !value.isInfinite else {
            return fallback
        }
        return max(0, min(1, value))
    }
}
