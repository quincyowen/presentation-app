import Foundation

// Written by the PC worker (pa6-swift-mask-inset).
public enum MaskInset {
    public static func clean(_ value: Double?) -> Double {
        guard let value = value, !value.isNaN, !value.isInfinite else {
            return 0.08
        }
        return max(0, min(0.4, value))
    }
}
