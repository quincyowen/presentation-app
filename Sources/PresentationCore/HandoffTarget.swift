import Foundation

// Written by the PC worker (pa11-swift-handoff-target).
public enum HandoffTarget {
    public static func pick(lost: OutputSnapshot, candidates: [OutputSnapshot]) -> OutputSnapshot? {
        let usable = candidates.filter { $0.id != lost.id && $0.enabled && $0.available }
        return usable.min { a, b in
            let aSame = a.kind == lost.kind
            let bSame = b.kind == lost.kind
            if aSame != bSame {
                return aSame
            }
            let aArea = a.width * a.height
            let bArea = b.width * b.height
            if aArea != bArea {
                return aArea > bArea
            }
            return a.name.lowercased() < b.name.lowercased()
        }
    }
}
