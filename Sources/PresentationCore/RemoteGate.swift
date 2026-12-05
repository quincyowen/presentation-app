import Foundation

/// Who is calling the control API. The operator and MCP use localhost. Phones do not.
public enum RemoteClientKind: Equatable {
    case local
    case remote
}

public enum RemoteGate {
    public static func kind(host: String) -> RemoteClientKind {
        let folded = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if folded == "localhost" || folded == "::1" || folded == "[::1]" || folded == "0:0:0:0:0:0:0:1" {
            return .local
        }
        if folded == "127.0.0.1" || folded.hasPrefix("127.") {
            return .local
        }
        return .remote
    }

    public static func bearer(_ header: String?) -> String? {
        guard let header else { return nil }
        let trimmed = header.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.lowercased().hasPrefix("bearer ") else { return nil }
        let token = String(trimmed.dropFirst(7)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty, token.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return nil }
        return token
    }

    /// A remote call needs the current pairing token. Localhost, including MCP, does not.
    public static func denial(host: String, authorization: String?, token: String) -> String? {
        if kind(host: host) == .local { return nil }
        let presented = bearer(authorization)
        guard PairingToken.isWellFormed(presented), PairingTokenMatch.matches(presented, token) else {
            return "Pair with the booth before calling the control API."
        }
        return nil
    }
}
