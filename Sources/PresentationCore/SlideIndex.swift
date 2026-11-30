import Foundation

// Stub for the PC worker: replace the body. The API is final.
public enum SlideIndex {
    public static func clamp(_ index: Int, count: Int) -> Int {
        if count <= 0 {
            return 0
        }
        return max(0, min(index, count - 1))
    }
}
