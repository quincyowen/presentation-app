import Foundation

// Written by the Mac worker (pa17b-swift-overrun-text).
public enum OverrunText {
    public static func text(name: String, overrunSeconds: Double) -> String {
        let n = name.trimmingCharacters(in: .whitespaces).isEmpty ? "Timer" : name.trimmingCharacters(in: .whitespaces)
        let s = Int(overrunSeconds.rounded(.down))
        
        if s <= 0 {
            return "\(n) is on time"
        } else if s < 60 {
            return "\(n) is over by \(s) sec"
        } else if s < 3600 {
            let m = s / 60
            let sec = s % 60
            return "\(n) is over by \(m):\(String(format: "%02d", sec))"
        } else {
            let h = s / 3600
            let m = (s % 3600) / 60
            let sec = s % 60
            return "\(n) is over by \(h):\(String(format: "%02d", m)):\(String(format: "%02d", sec))"
        }
    }
}
