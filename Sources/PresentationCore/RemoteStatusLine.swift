import Foundation

// Written by the Mac worker (pa17b-swift-remote-status-line).
public enum RemoteStatusLine {
    public static func text(connected: Bool, hostName: String, retryInSeconds: Int?, paired: Bool) -> String {
        if !paired {
            return "Not paired"
        }
        
        if connected {
            let h = hostName.trimmingCharacters(in: .whitespaces)
            let host = h.isEmpty ? "your Mac" : h
            return "Connected to \(host)"
        }
        
        if retryInSeconds == nil {
            let h = hostName.trimmingCharacters(in: .whitespaces)
            let host = h.isEmpty ? "your Mac" : h
            return "Can't reach \(host)"
        }
        
        if retryInSeconds! <= 0 {
            let h = hostName.trimmingCharacters(in: .whitespaces)
            let host = h.isEmpty ? "your Mac" : h
            return "Reconnecting to \(host)..."
        }
        
        let h = hostName.trimmingCharacters(in: .whitespaces)
        let host = h.isEmpty ? "your Mac" : h
        return "Can't reach \(host). Retrying in \(retryInSeconds!)s"
    }
}
