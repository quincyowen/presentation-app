import Foundation

// Written by the Mac worker (pa13-swift-paired-device-rows).
public struct PairedDeviceRow: Equatable {
    public var id: String
    public var name: String
    public var detail: String

    public init(id: String, name: String, detail: String) {
        self.id = id
        self.name = name
        self.detail = detail
    }
}

public enum PairedDeviceRows {
    public static func rows(_ devices: [PairedDevice], now: Double) -> [PairedDeviceRow] {
        let sortedDevices = devices.sorted { a, b in
            if a.pairedAt != b.pairedAt {
                return a.pairedAt > b.pairedAt
            }
            return name(a).lowercased() < name(b).lowercased()
        }
        
        return sortedDevices.map { device in
            let name = device.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let displayName = name.isEmpty ? device.id : name
            
            let secondsAgo = max(0, now - device.pairedAt)
            let detail = ago(secondsAgo)
            
            return PairedDeviceRow(id: device.id, name: displayName, detail: detail)
        }
    }
    
    private static func name(_ device: PairedDevice) -> String {
        return device.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private static func ago(_ seconds: Double) -> String {
        if seconds < 60 {
            return "Paired just now"
        } else if seconds < 3600 {
            let minutes = Int(seconds / 60)
            return plural(minutes, "minute")
        } else if seconds < 86400 {
            let hours = Int(seconds / 3600)
            return plural(hours, "hour")
        } else {
            let days = Int(seconds / 86400)
            return plural(days, "day")
        }
    }
    
    private static func plural(_ n: Int, _ word: String) -> String {
        if n == 1 {
            return "Paired 1 \(word) ago"
        } else {
            return "Paired \(n) \(word)s ago"
        }
    }
}
