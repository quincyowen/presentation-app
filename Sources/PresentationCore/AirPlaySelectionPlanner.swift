import Foundation

// Written by the Mac worker (pa15-swift-airplay-selection-planner).
public enum AirPlaySelectionPlanner {
    public static func plan(outputs: [String], receivers: [String], saved: [String: String]) -> [String: String] {
        var result: [String: String] = [:]
        var used = Set<String>()
        
        // Pass 1: Assign saved receivers that are still available
        for output in outputs {
            if let savedReceiver = saved[output], receivers.contains(savedReceiver) && !used.contains(savedReceiver) {
                result[output] = savedReceiver
                used.insert(savedReceiver)
            }
        }
        
        // Pass 2: Assign remaining outputs with available receivers
        var free = receivers.sorted().filter { !used.contains($0) }
        for output in outputs {
            if result[output] == nil && !free.isEmpty {
                result[output] = free.removeFirst()
            }
        }
        
        return result
    }
}
