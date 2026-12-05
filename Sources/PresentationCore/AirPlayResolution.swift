import Foundation

// Written by the PC worker (pa11-swift-airplay-resolution).
public enum AirPlayResolution {
    public static func size(for text: String?) -> (width: Int, height: Int) {
        let trimmedText = (text ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        
        switch trimmedText {
        case "720p", "720":
            return (width: 1280, height: 720)
        case "4k", "2160p", "uhd":
            return (width: 3840, height: 2160)
        default:
            return (width: 1920, height: 1080)
        }
    }
}
