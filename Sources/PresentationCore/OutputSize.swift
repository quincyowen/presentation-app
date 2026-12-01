import Foundation

// Written by the PC worker (pa9-swift-output-size).
public enum OutputSize {
    public static func clean(_ value: Int?, fallback: Int) -> Int {
        guard let value = value else {
            return fallback
        }
        
        if value < 16 {
            return fallback
        }
        
        if value > 7680 {
            return 7680
        }
        
        return value
    }
}
