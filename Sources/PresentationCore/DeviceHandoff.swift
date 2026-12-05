import Foundation

// Written by the Mac worker (pa15-swift-device-handoff).
public struct ControllerCandidate: Equatable {
    public var id: String
    public var kind: String
    public var batteryPercent: Int?
    public var lastSeen: Double

    public init(id: String, kind: String, batteryPercent: Int?, lastSeen: Double) {
        self.id = id
        self.kind = kind
        self.batteryPercent = batteryPercent
        self.lastSeen = lastSeen
    }
}

public enum DeviceHandoff {
    public static func next(_ candidates: [ControllerCandidate], excluding: String?, now: Double, staleAfter: Double) -> String? {
        let kept = candidates.filter { candidate in
            // Exclude the candidate with id equal to excluding
            guard candidate.id != excluding else {
                return false
            }
            
            // Exclude candidates whose lastSeen is older than staleAfter
            guard now - candidate.lastSeen <= staleAfter else {
                return false
            }
            
            // Exclude candidates with battery below 15 (if battery is not nil)
            guard candidate.batteryPercent == nil || candidate.batteryPercent! >= 15 else {
                return false
            }
            
            return true
        }
        
        // Sort by rank, then battery value descending, then id ascending
        return kept.sorted { a, b in
            let ra = rank(a.kind)
            let rb = rank(b.kind)
            
            if ra != rb {
                return ra < rb
            }
            
            let ba = a.batteryPercent ?? 100
            let bb = b.batteryPercent ?? 100
            
            if ba != bb {
                return ba > bb
            }
            
            return a.id < b.id
        }.first?.id
    }
    
    private static func rank(_ kind: String) -> Int {
        let trimmedKind = kind.trimmingCharacters(in: .whitespaces).lowercased()
        switch trimmedKind {
        case "mac":
            return 0
        case "ipad":
            return 1
        case "iphone":
            return 2
        default:
            return 3
        }
    }
}
