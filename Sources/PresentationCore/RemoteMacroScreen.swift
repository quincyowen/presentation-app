import Foundation

// Written by the Mac worker (pa13-swift-remote-macro-screen).
public struct RemoteMacroScreen: Equatable {
    public var grid: [[RemoteMacroRow]]
    public var emptyText: String?

    public init(grid: [[RemoteMacroRow]], emptyText: String?) {
        self.grid = grid
        self.emptyText = emptyText
    }

    public static func make(cues: JSONValue?, filter: String, columns: Int) -> RemoteMacroScreen {
        let all = RemoteMacroRows.rows(from: cues)
        let query = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let kept: [RemoteMacroRow]
        if query.isEmpty {
            kept = all
        } else {
            let q = query.lowercased()
            kept = all.filter { 
                $0.title.lowercased().contains(q) || 
                $0.detail.lowercased().contains(q) || 
                $0.id.lowercased().contains(q) 
            }
        }
        
        let grid = RemoteGrid.layout(count: kept.count, columns: columns).map { 
            $0.map { kept[$0] } 
        }
        
        let emptyText: String?
        if all.isEmpty {
            emptyText = "No cues yet"
        } else if kept.isEmpty {
            emptyText = "No cues match \"\(query)\""
        } else {
            emptyText = nil
        }
        
        return RemoteMacroScreen(grid: grid, emptyText: emptyText)
    }

    public static func fireRequest(for row: RemoteMacroRow) -> APIRequest? {
        return RemoteMacroRequest.fire(id: row.id)
    }
}
