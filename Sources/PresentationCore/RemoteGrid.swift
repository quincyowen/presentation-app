import Foundation

// Written by the PC worker (pa11-swift-remote-grid-layout).
public enum RemoteGrid {
    public static func layout(count: Int, columns: Int) -> [[Int]] {
        // Handle edge cases
        if count <= 0 {
            return []
        }
        
        // Clamp columns to valid range [1, 6]
        let width = max(1, min(columns, 6))
        
        // Create rows of button indexes
        var result: [[Int]] = []
        var currentIndex = 0
        
        while currentIndex < count {
            var row: [Int] = []
            for _ in 0..<width where currentIndex < count {
                row.append(currentIndex)
                currentIndex += 1
            }
            result.append(row)
        }
        
        return result
    }
}
