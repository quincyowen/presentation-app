import Foundation

// Written by the PC worker (pa11-swift-airplay-assign).
public enum AirPlayRouting {
    public static func assign(outputIDs: [String], receivers: [AirPlayReceiver], existing: [String: String]) -> [String: String] {
        let usable = Set(receivers.filter { $0.isAvailable }.map { $0.id })
        let wanted = Set(outputIDs)
        var result: [String: String] = [:]
        for (output, receiver) in existing where wanted.contains(output) && usable.contains(receiver) {
            result[output] = receiver
        }
        let taken = Set(result.values)
        var free = receivers.filter { $0.isAvailable && !taken.contains($0.id) }.sorted { $0.name.lowercased() < $1.name.lowercased() }.map { $0.id }
        for output in outputIDs where result[output] == nil {
            if free.isEmpty { break }
            result[output] = free.removeFirst()
        }
        return result
    }
}
