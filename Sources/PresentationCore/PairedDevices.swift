import Foundation

// Written by the PC worker (pa11-swift-paired-devices).
public struct PairedDevice: Codable, Equatable {
    public var id: String
    public var name: String
    public var pairedAt: Double

    public init(id: String, name: String, pairedAt: Double) {
        self.id = id
        self.name = name
        self.pairedAt = pairedAt
    }
}

public enum PairedDevices {
    public static let limit = 20

    public static func adding(_ list: [PairedDevice], _ device: PairedDevice) -> [PairedDevice] {
        // Remove any entry with the same id as device
        var result = list.filter { $0.id != device.id }
        
        // Append the new device
        result.append(device)
        
        // If the list is now longer than limit, sort by pairedAt (oldest first) and remove oldest entries
        if result.count > limit {
            result.sort { $0.pairedAt < $1.pairedAt }
            result = Array(result.dropFirst(result.count - limit))
        }
        
        return result
    }

    public static func removing(_ list: [PairedDevice], id: String) -> [PairedDevice] {
        return list.filter { $0.id != id }
    }
}
