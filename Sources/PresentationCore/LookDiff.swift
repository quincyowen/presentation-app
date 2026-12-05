import Foundation

// Written by the Mac worker (pa17b-swift-look-diff).
public enum LookDiff {
    public static func changes(current: [String: String], look: [String: String]) -> [String] {
        var result: [String] = []
        
        for output in look.keys.sorted() {
            if let preset = look[output] {
                if let currentValue = current[output] {
                    if currentValue != preset {
                        result.append("\(output): \(currentValue) -> \(preset)")
                    }
                } else {
                    result.append("\(output): set to \(preset)")
                }
            }
        }
        
        return result
    }
}
