import Foundation

// Written by the PC worker (pa11-swift-remote-auth-header).
public enum RemoteAuth {
    public static func header(token: String?) -> String? {
        guard let token = token?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty, token.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            return nil
        }
        return "Bearer " + token
    }
}
