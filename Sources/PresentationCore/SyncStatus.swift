import Foundation

// Written by the Mac worker (pa17b-swift-sync-status).
public enum SyncStatus {
    public static func text(lastSync: Double?, now: Double) -> String {
        if lastSync == nil {
            return "Never synced"
        }
        
        let d = max(now - lastSync!, 0)
        
        if d < 60 {
            return "Synced just now"
        } else if d < 3600 {
            return "Synced \(Int(d / 60)) min ago"
        } else if d < 86400 {
            return "Synced \(Int(d / 3600)) h ago"
        } else {
            return "Synced \(Int(d / 86400)) d ago"
        }
    }

    public static func needsSync(lastSync: Double?, now: Double, interval: Double) -> Bool {
        if lastSync == nil {
            return true
        }
        
        return now - lastSync! >= interval
    }
}
