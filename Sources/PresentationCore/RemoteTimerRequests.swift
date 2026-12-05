import Foundation

// Written by the PC worker (pa11-swift-remote-timer-requests).
public enum RemoteTimerRequests {
    public static func quickStart(name: String, minutes: Int) -> APIRequest? {
        guard (1...180).contains(minutes) else {
            return nil
        }
        
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = clean.isEmpty ? "Timer" : clean
        
        return APIRequest(
            method: "POST",
            path: "/v1/timers",
            body: [
                "name": .string(displayName),
                "mode": "countdown",
                "seconds": .number(Double(minutes * 60))
            ]
        )
    }

    public static func clear(name: String) -> APIRequest? {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !clean.isEmpty else {
            return nil
        }
        
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        guard let encoded = clean.addingPercentEncoding(withAllowedCharacters: allowed) else {
            return nil
        }
        
        return APIRequest(
            method: "DELETE",
            path: "/v1/timers/\(encoded)"
        )
    }
}
