import Foundation

// Stub for the PC worker: replace the body of seconds(from:). The API is final.
public enum AutoAdvance {
    public static func seconds(from value: Double?) -> Double {
        guard let value = value, !value.isNaN, !value.isInfinite, value > 0 else {
            return 0
        }
        return min(max(value, 1), 600)
    }
}
