import Foundation

// Written by the Mac worker (pa13-swift-remote-song-rows).
public struct RemoteSongRow: Equatable {
    public var id: String
    public var title: String
    public var detail: String

    public init(id: String, title: String, detail: String) {
        self.id = id
        self.title = title
        self.detail = detail
    }
}

public enum RemoteSongRows {
    public static func rows(from json: JSONValue?, search: String) -> [RemoteSongRow] {
        var rows: [RemoteSongRow] = []
        var seen = Set<String>()
        
        let songs = json?["songs"]?.array ?? []
        for entry in songs {
            // Extract and validate id
            guard let id = entry["id"]?.string else { continue }
            let trimmedId = id.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedId.isEmpty || seen.contains(trimmedId) { continue }
            seen.insert(trimmedId)
            
            // Extract title
            let title = entry["title"]?.string ?? ""
            let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let finalTitle = trimmedTitle.isEmpty ? "Untitled" : trimmedTitle
            
            // Extract detail
            let linesPerSlide = entry["linesPerSlide"]?.int
            let detail = if let n = linesPerSlide {
                n == 1 ? "1 line per slide" : "\(n) lines per slide"
            } else {
                ""
            }
            
            rows.append(RemoteSongRow(id: trimmedId, title: finalTitle, detail: detail))
        }
        
        // Filter by search query
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !query.isEmpty {
            rows = rows.filter { $0.title.lowercased().contains(query) }
        }
        
        // Sort by title then by id
        rows.sort { a, b in
            let x = a.title.lowercased()
            let y = b.title.lowercased()
            return x != y ? x < y : a.id < b.id
        }
        
        return rows
    }
}
