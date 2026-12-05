import Foundation

// Written by the Mac worker (pa14-swift-quick-search).
public struct SearchEntry: Equatable {
    public var id: String
    public var title: String

    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

public enum QuickSearch {
    public static func rank(_ query: String, in entries: [SearchEntry], limit: Int) -> [String] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty {
            return []
        }
        
        var scored: [(rank: Int, title: String, id: String)] = []
        
        for entry in entries {
            let t = entry.title.lowercased()
            
            let rank: Int
            if t.hasPrefix(q) {
                rank = 0
            } else if t.split(separator: " ").contains { $0.hasPrefix(q) } {
                rank = 1
            } else if t.contains(q) {
                rank = 2
            } else {
                continue // Skip entries that don't match any criteria
            }
            
            scored.append((rank: rank, title: t, id: entry.id))
        }
        
        return scored.sorted { a, b in
            if a.rank != b.rank {
                return a.rank < b.rank
            }
            if a.title != b.title {
                return a.title < b.title
            }
            return a.id < b.id
        }.prefix(max(limit, 0)).map { $0.id }
    }
}
