import Foundation

public enum FadeSeconds {
    public static func clean(_ value: Double?) -> Double {
        guard let value = value, !value.isNaN, !value.isInfinite else {
            return 0.4
        }
        return max(0, min(10, value))
    }
}
