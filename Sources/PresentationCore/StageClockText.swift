import Foundation

// Written by the Mac worker (pa17b-swift-stage-clock-text).
public enum StageClockText {
    public static func text(secondsSinceMidnight: Double, use24Hour: Bool, showSeconds: Bool) -> String {
        let s = ((Int(secondsSinceMidnight) % 86400) + 86400) % 86400
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        
        if use24Hour {
            if showSeconds {
                return String(format: "%02d:%02d:%02d", h, m, sec)
            } else {
                return String(format: "%02d:%02d", h, m)
            }
        } else {
            let h12 = h % 12 == 0 ? 12 : h % 12
            if showSeconds {
                let ampm = h < 12 ? " AM" : " PM"
                return String(format: "%d:%02d:%02d", h12, m, sec) + ampm
            } else {
                let ampm = h < 12 ? " AM" : " PM"
                return String(format: "%d:%02d", h12, m) + ampm
            }
        }
    }
}
