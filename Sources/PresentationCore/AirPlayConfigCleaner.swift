import Foundation

// Written by the PC worker (pa11-swift-airplay-config-clean).
public enum AirPlayConfigCleaner {
    public static func clean(_ json: [String: JSONValue]) -> AirPlayConfig? {
        guard let receiver = json["receiver"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines), !receiver.isEmpty else {
            return nil
        }
        
        let name = (json["name"]?.string?.trimmingCharacters(in: .whitespaces) ?? "AirPlay").prefix(40)
        
        let resolution: String
        if let res = json["resolution"]?.string?.trimmingCharacters(in: .whitespaces).lowercased(), ["720p", "1080p", "4k"].contains(res) {
            resolution = res
        } else {
            resolution = "1080p"
        }
        
        let frameRate: Int
        if json["frame_rate"]?.int == 60 {
            frameRate = 60
        } else {
            frameRate = 30
        }
        
        return AirPlayConfig(receiverID: receiver, name: String(name), resolution: resolution, frameRate: frameRate)
    }
}
