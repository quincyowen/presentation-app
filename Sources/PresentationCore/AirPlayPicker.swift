import Foundation

// Written by the PC worker (pa11-swift-airplay-pick).
public enum AirPlayPicker {
    public static func pick(preferred: String?, receivers: [AirPlayReceiver]) -> AirPlayReceiver? {
        let wanted = preferred?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let availableReceivers = receivers.filter { $0.isAvailable }
        
        if wanted.isEmpty {
            return availableReceivers.min { $0.name.lowercased() < $1.name.lowercased() }
        } else {
            if let exactMatch = availableReceivers.first(where: { $0.id == wanted }) {
                return exactMatch
            }
            if let caseInsensitiveMatch = availableReceivers.first(where: { $0.name.lowercased() == wanted.lowercased() }) {
                return caseInsensitiveMatch
            }
            return nil
        }
    }
}
