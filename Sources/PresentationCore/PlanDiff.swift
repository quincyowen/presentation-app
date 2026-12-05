import Foundation

// Written by the Mac worker (pa14-swift-plan-diff).
public struct PlanItemRef: Equatable {
    public var id: String
    public var title: String

    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

public struct PlanChanges: Equatable {
    public var added: [String]
    public var removed: [String]
    public var moved: [String]
    public var retitled: [String]

    public init(added: [String], removed: [String], moved: [String], retitled: [String]) {
        self.added = added
        self.removed = removed
        self.moved = moved
        self.retitled = retitled
    }
}

public enum PlanDiff {
    public static func changes(old: [PlanItemRef], new: [PlanItemRef]) -> PlanChanges {
        let oldIDs = old.map { $0.id }
        let newIDs = new.map { $0.id }
        
        // Find added items (in new but not in old)
        let added = newIDs.filter { !oldIDs.contains($0) }
        
        // Find removed items (in old but not in new)
        let removed = oldIDs.filter { !newIDs.contains($0) }
        
        // Find common items in both plans
        let oldCommon = oldIDs.filter { newIDs.contains($0) }
        let newCommon = newIDs.filter { oldIDs.contains($0) }
        
        // Find moved items (common items whose index differs between old and new)
        var moved: [String] = []
        for (i, id) in newCommon.enumerated() {
            if let oldIndex = oldCommon.firstIndex(of: id), oldIndex != i {
                moved.append(id)
            }
        }
        
        // Find retitled items (common items whose title differs)
        var retitled: [String] = []
        for item in new {
            if let before = old.first(where: { $0.id == item.id }), before.title != item.title {
                retitled.append(item.id)
            }
        }
        
        return PlanChanges(added: added, removed: removed, moved: moved, retitled: retitled)
    }
}
