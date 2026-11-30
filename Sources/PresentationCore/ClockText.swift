import Foundation

public enum ClockText {
    public static func format(_ interval: TimeInterval) -> String {
        let sign = interval < 0 ? "-" : ""
        let magnitude = interval < 0 ? abs(interval).rounded(.up) : abs(interval).rounded(.down)
        let total = Int(magnitude)
        return String(format: "%@%d:%02d", sign, total / 60, total % 60)
    }
}
