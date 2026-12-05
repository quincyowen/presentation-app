import Foundation

// Written by the Mac worker (pa15-swift-prop-state).
public enum PropAction: String {
    case on
    case off
    case toggle
}

public enum PropState {
    public static func apply(active: [String], prop: String, action: PropAction) -> [String] {
        var base = Set(active)
        let p = prop.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // If p is empty, return base as is
        guard !p.isEmpty else {
            return base.sorted()
        }
        
        switch action {
        case .on:
            base.insert(p)
        case .off:
            base.remove(p)
        case .toggle:
            if base.contains(p) {
                base.remove(p)
            } else {
                base.insert(p)
            }
        }
        
        return base.sorted()
    }

    public static func clearAll(active: [String], keep: [String]) -> [String] {
        let activeSet = Set(active)
        let keepSet = Set(keep)
        let result = activeSet.intersection(keepSet)
        return result.sorted()
    }
}
