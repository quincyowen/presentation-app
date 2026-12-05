import Foundation

// Written by the Mac worker (pa15-swift-pairing-screen).
public enum PairingScreenState: Equatable {
    case idle
    case showingCode(code: String, secondsLeft: Int)
    case paired(name: String)
    case failed(message: String)
}

public enum PairingScreen {
    private static func clean(_ s: String?) -> String {
        return (s ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    public static func state(code: String?, expiresAt: Double?, now: Double, pairedName: String?, error: String?) -> PairingScreenState {
        let cleanCode = clean(code)
        let cleanPairedName = clean(pairedName)
        let cleanError = clean(error)
        
        if !cleanError.isEmpty {
            return .failed(message: cleanError)
        } else if !cleanPairedName.isEmpty {
            return .paired(name: cleanPairedName)
        } else if !cleanCode.isEmpty {
            if let expiresAt = expiresAt, expiresAt > now {
                let secondsLeft = Int((expiresAt - now).rounded(.up))
                return .showingCode(code: cleanCode, secondsLeft: secondsLeft)
            } else {
                return .failed(message: "Code expired")
            }
        } else {
            return .idle
        }
    }

    public static func title(_ state: PairingScreenState) -> String {
        switch state {
        case .idle:
            return "Pair a remote"
        case let .showingCode(code, secondsLeft):
            return "Enter \(code) on your iPhone or iPad (\(secondsLeft)s)"
        case let .paired(name):
            return "Paired with \(name)"
        case let .failed(message):
            return "Pairing failed: \(message)"
        }
    }
}
