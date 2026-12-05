import Foundation

// Written by the PC worker (pa11-swift-handoff-chain).
public enum HandoffChain {
    public static func next(after current: String?, chain: [String], unavailable: Set<String>) -> String? {
        // If chain is empty, return nil
        guard !chain.isEmpty else {
            return nil
        }
        
        // Find the starting index
        let startIndex: Int
        if let current = current, let index = chain.firstIndex(of: current) {
            // Start after the first occurrence of current
            startIndex = index + 1
        } else {
            // Start from the beginning
            startIndex = 0
        }
        
        // Look for the first available entry from startIndex onwards
        for i in startIndex..<chain.count {
            let entry = chain[i]
            if !unavailable.contains(entry) && (current == nil || entry != current!) {
                return entry
            }
        }
        
        // No suitable entry found
        return nil
    }
}
