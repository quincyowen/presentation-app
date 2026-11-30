import Foundation

public enum SlideCounter {
    public static func text(index: Int, count: Int) -> String {
        if count <= 0 {
            return ""
        }
        let clampedIndex = max(0, min(index, count - 1))
        return "\(clampedIndex + 1) of \(count)"
    }
}
