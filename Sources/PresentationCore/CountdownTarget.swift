import Foundation

// Written by the Mac worker (pa16-swift-countdown-target).
public enum CountdownTarget {
    public static func seconds(untilHour hour: Int, minute: Int, now: Date, calendar: Calendar) -> Int? {
        // Return nil unless hour is 0...23 and minute is 0...59
        guard hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59 else {
            return nil
        }
        
        // Create target date components
        var parts = calendar.dateComponents([.year, .month, .day], from: now)
        parts.hour = hour
        parts.minute = minute
        parts.second = 0
        
        // Create target date
        guard var target = calendar.date(from: parts) else {
            return nil
        }
        
        // If target is before now, move it one day later
        if target < now {
            target = calendar.date(byAdding: .day, value: 1, to: target)!
        }
        
        // Return the difference in seconds
        return Int(target.timeIntervalSince(now))
    }

    public static func label(hour: Int, minute: Int) -> String {
        // Format as 12-hour time
        let h12 = hour % 12 == 0 ? 12 : hour % 12
        let ampm = hour < 12 ? "AM" : "PM"
        return String(format: "%d:%02d %@", h12, minute, ampm)
    }
}
