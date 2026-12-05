import Foundation

// Written by the Mac worker (pa15-swift-pco-item-mapping).
public enum PCOItemMapper {
    public static func kind(itemType: String, title: String, hasSong: Bool) -> String {
        let t = itemType.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let name = title.lowercased()
        
        if hasSong || t == "song" {
            return "song"
        } else if t == "header" {
            return "header"
        } else if t == "media" {
            return "video"
        } else {
            if name.contains("scripture") || name.contains("reading") {
                return "scripture"
            } else if name.contains("announce") {
                return "announcement"
            } else if name.contains("sermon") || name.contains("message") {
                return "sermon"
            } else {
                return "item"
            }
        }
    }

    public static func lengthText(seconds: Int?) -> String {
        guard let s = seconds, s > 0 else {
            return ""
        }
        
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        
        if h < 1 {
            return String(format: "%d:%02d", m, sec)
        } else {
            return String(format: "%d:%02d:%02d", h, m, sec)
        }
    }
}
