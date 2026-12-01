import Foundation

// Written by the PC worker (pa9-swift-timer-seconds).
public enum TimerSeconds {
    public static func clean(_ value: Any?) -> Double {
        if let value = value as? Double {
            var n = value
            if n.isNaN || n.isInfinite || n < 0 {
                return 0
            }
            return min(n, 86400)
        } else if let value = value as? Int {
            var n = Double(value)
            if n.isNaN || n.isInfinite || n < 0 {
                return 0
            }
            return min(n, 86400)
        } else if let value = value as? String {
            if let n = Double(value.trimmingCharacters(in: .whitespaces)) {
                if n.isNaN || n.isInfinite || n < 0 {
                    return 0
                }
                return min(n, 86400)
            }
        }
        return 0
    }
}
