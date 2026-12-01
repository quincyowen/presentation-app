import Foundation

// Written by the PC worker (pa8-swift-item-number).
public enum ItemNumber {
    public static func parse(_ text: String) -> Int? {
        if let number = Int(text), number >= 0 {
            return number
        }
        return nil
    }
}
