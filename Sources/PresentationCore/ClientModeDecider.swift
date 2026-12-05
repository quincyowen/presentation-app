import Foundation

// Written by the Mac worker (pa15-swift-client-mode).
public enum ClientMode: String, Equatable {
    case remote
    case standalone
    case pairing
}

public enum ClientModeDecider {
    public static func decide(prefersStandalone: Bool, hasSavedHost: Bool, hostReachable: Bool, failedAttempts: Int) -> ClientMode {
        if prefersStandalone {
            return .standalone
        }
        if !hasSavedHost {
            return .pairing
        }
        if hostReachable {
            return .remote
        }
        if failedAttempts >= 3 {
            return .standalone
        }
        return .remote
    }

    public static func banner(_ mode: ClientMode, hostName: String) -> String {
        switch mode {
        case .remote:
            let trimmedHostName = hostName.trimmingCharacters(in: .whitespacesAndNewlines)
            return "Controlling \(trimmedHostName.isEmpty ? "your Mac" : trimmedHostName)"
        case .standalone:
            return "Standalone mode: running on this device"
        case .pairing:
            return "Pair with a Mac to use Remote mode"
        }
    }
}
