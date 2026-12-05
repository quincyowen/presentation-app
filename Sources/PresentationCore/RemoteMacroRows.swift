import Foundation

// Written by the PC worker (pa11-swift-remote-macro-rows).
public struct RemoteMacroRow: Equatable {
    public var id: String
    public var title: String
    public var detail: String

    public init(id: String, title: String, detail: String) {
        self.id = id
        self.title = title
        self.detail = detail
    }
}

public enum RemoteMacroRows {
    public static func rows(from json: JSONValue?) -> [RemoteMacroRow] {
        guard let cuesArray = json?["cues"]?.array else {
            return []
        }
        
        var result: [RemoteMacroRow] = []
        
        for entry in cuesArray {
            // Get and trim the id
            guard let idString = entry["id"]?.string, !idString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                continue
            }
            
            let id = idString.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Get and trim the name
            let name = entry["name"]?.string ?? ""
            let title = name.isEmpty ? id : name.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Get and trim the detail
            let detail = entry["detail"]?.string ?? ""
            
            result.append(RemoteMacroRow(id: id, title: title, detail: detail))
        }
        
        return result
    }
}
