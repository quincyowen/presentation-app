import Foundation

// Written by the PC worker (pa11-swift-handoff-layers).
public enum HandoffLayers {
    public static func merged(target: [LayerKind], lost: [LayerKind]) -> [LayerKind] {
        let allLayers = Set(target + lost)
        return LayerKind.allCases.filter { allLayers.contains($0) }
    }
}
