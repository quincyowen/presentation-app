import Foundation

// Written by the PC worker (pa9-swift-item-step).
public enum ItemStep {
    public static func target(current: Int, step: Int, count: Int) -> Int? {
        let t = current + step
        if t >= 0 && t < count {
            return t
        } else {
            return nil
        }
    }
}
