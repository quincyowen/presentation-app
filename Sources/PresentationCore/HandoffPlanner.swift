import Foundation

// Written by the Mac worker (pa13-swift-handoff-planner).
public struct HandoffPlan: Equatable {
    public var lostID: String
    public var lostName: String
    public var targetID: String
    public var targetName: String
    public var layers: [LayerKind]

    public init(lostID: String, lostName: String, targetID: String, targetName: String, layers: [LayerKind]) {
        self.lostID = lostID
        self.lostName = lostName
        self.targetID = targetID
        self.targetName = targetName
        self.layers = layers
    }
}

public enum HandoffPlanner {
    public static func plan(lostID: String, outputs: [OutputSnapshot], chain: [String]) -> HandoffPlan? {
        guard let lost = outputs.first(where: { $0.id == lostID }) else {
            return nil
        }
        
        let ids = Set(outputs.map { $0.id })
        var unavailable = Set(outputs.filter { !($0.id != lostID && $0.enabled && $0.available) }.map { $0.id })
        unavailable.formUnion(chain.filter { !ids.contains($0) })
        unavailable.insert(lostID)
        
        var target: OutputSnapshot? = nil
        if let id = HandoffChain.next(after: nil, chain: chain, unavailable: unavailable) {
            target = outputs.first(where: { $0.id == id })
        }
        if target == nil {
            target = HandoffTarget.pick(lost: lost, candidates: outputs)
        }
        guard let chosen = target else {
            return nil
        }
        
        return HandoffPlan(
            lostID: lost.id,
            lostName: lost.name,
            targetID: chosen.id,
            targetName: chosen.name,
            layers: HandoffLayers.merged(target: chosen.layers, lost: lost.layers)
        )
    }
}
