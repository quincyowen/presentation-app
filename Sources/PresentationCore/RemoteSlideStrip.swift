import Foundation

// Written by the Mac worker (pa16-swift-remote-slide-strip).
public enum RemoteSlideStrip {
    public static func window(count: Int, current: Int, size: Int) -> [Int] {
        if count <= 0 || size <= 0 {
            return []
        }
        if size >= count {
            return Array(0..<count)
        }
        
        let c = min(max(current, 0), count - 1)
        let start = min(max(c - size / 2, 0), count - size)
        return Array(start..<(start + size))
    }
}
