import Foundation

// Written by the PC worker (pa7-swift-move-direction).
public enum MoveDirection {
    public static func clean(_ value: Int?) -> Int {
        if let value = value, value < 0 {
            return -1
        } else {
            return 1
        }
    }
}
