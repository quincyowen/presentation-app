import Foundation

// Written by the Mac worker (pa15-swift-pco-token).
public struct PCOToken: Equatable {
    public var accessToken: String
    public var refreshToken: String
    public var expiresAt: Double

    public init(accessToken: String, refreshToken: String, expiresAt: Double) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }
}

public enum PCOTokenPolicy {
    public static func parse(_ json: JSONValue?, now: Double) -> PCOToken? {
        guard let access = json?["access_token"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !access.isEmpty,
              let refresh = json?["refresh_token"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !refresh.isEmpty,
              let expiresIn = json?["expires_in"]?.double,
              expiresIn > 0 else {
            return nil
        }
        
        let created = json?["created_at"]?.double ?? now
        return PCOToken(accessToken: access, refreshToken: refresh, expiresAt: created + expiresIn)
    }

    public static func needsRefresh(_ token: PCOToken?, now: Double, margin: Double) -> Bool {
        guard let token = token else {
            return true
        }
        
        return now + margin >= token.expiresAt
    }
}
