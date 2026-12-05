import Foundation

// Written by the PC worker (pa11-swift-remote-timer-rows).
public struct RemoteTimerRow: Equatable {
    public var name: String
    public var text: String
    public var isOverrun: Bool

    public init(name: String, text: String, isOverrun: Bool) {
        self.name = name
        self.text = text
        self.isOverrun = isOverrun
    }
}

public enum RemoteTimerRows {
    public static func rows(from json: JSONValue?) -> [RemoteTimerRow] {
        guard let timersArray = json?["timers"]?.array else {
            return []
        }
        
        var rows: [RemoteTimerRow] = []
        
        for entry in timersArray {
            // Get name and trim it
            let name = entry["name"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines)
            // Skip if name is nil or empty
            guard let name = name, !name.isEmpty else {
                continue
            }
            
            // Get text or default to "--:--"
            let text = entry["text"]?.string ?? "--:--"
            
            // Get overrun or default to false
            let isOverrun = entry["overrun"]?.bool ?? false
            
            rows.append(RemoteTimerRow(name: name, text: text, isOverrun: isOverrun))
        }
        
        return rows
    }
}
