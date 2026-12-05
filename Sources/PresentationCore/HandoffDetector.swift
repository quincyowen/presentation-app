import Foundation

// Written by the PC worker (pa11-swift-handoff-detector).
public enum HandoffDetector {
    public static func lostOutputs(previous: [OutputSnapshot], current: [OutputSnapshot]) -> [String] {
        var lostIds: [String] = []
        
        // Create a set of current output IDs for efficient lookup
        let currentIds = Set(current.map { $0.id })
        
        // Go through previous outputs in order
        for previousOutput in previous {
            // An output is lost if it was enabled and available in previous,
            // and either:
            // 1. It's missing from current, or
            // 2. It's in current but not available
            if previousOutput.enabled && previousOutput.available {
                if !currentIds.contains(previousOutput.id) || 
                   !current.first(where: { $0.id == previousOutput.id })!.available {
                    lostIds.append(previousOutput.id)
                }
            }
        }
        
        return lostIds
    }
}
