import Foundation

// Written by the Mac worker (pa16-swift-stage-layout).
public struct StageLayout: Equatable {
    public var name: String
    public var zones: [String]

    public init(name: String, zones: [String]) {
        self.name = name
        self.zones = zones
    }
}

public enum StageLayouts {
    public static func problems(_ layout: StageLayout) -> [String] {
        var result: [String] = []
        
        // Check if name is required
        if layout.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            result.append("Name is required")
        }
        
        // Check if zones is empty
        if layout.zones.isEmpty {
            result.append("Add at least one zone")
        }
        
        // Known zones
        let known = ["currentSlide", "nextSlide", "clock", "timer", "notes", "message"]
        var seen: [String] = []
        
        // Check each zone
        for zone in layout.zones {
            if !known.contains(zone) {
                result.append("Unknown zone: \(zone)")
            } else if seen.contains(zone) {
                result.append("Duplicate zone: \(zone)")
            } else {
                seen.append(zone)
            }
        }
        
        return result
    }
}
