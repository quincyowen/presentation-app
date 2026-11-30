import Foundation

// Stub for the PC worker: replace the body of text(index:count:). The API is final.
public enum SlideCounter {
    public static func text(index: Int, count: Int) -> String {
        if count <= 0 {
            return ""
        }
        let clampedIndex = max(0, min(index, count - 1))
        return "\(clampedIndex + 1) of \(count)"
    }
}
