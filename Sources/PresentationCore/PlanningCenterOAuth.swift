import Foundation
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

public struct PlanningCenterToken: Codable, Equatable {
    public var accessToken: String
    public var refreshToken: String
    public var expiresAt: Date

    public init(accessToken: String, refreshToken: String, expiresAt: Date) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }

    public func needsRefresh(at now: Date, within seconds: TimeInterval = 60) -> Bool {
        expiresAt.timeIntervalSince(now) <= seconds
    }
}

public protocol PlanningCenterTokenStore {
    func save(_ token: PlanningCenterToken) throws
    func load() throws -> PlanningCenterToken?
    func clear() throws
}

public final class MemoryPlanningCenterStore: PlanningCenterTokenStore {
    public var token: PlanningCenterToken?
    public init() {}
    public func save(_ token: PlanningCenterToken) { self.token = token }
    public func load() -> PlanningCenterToken? { token }
    public func clear() { token = nil }
}

public enum PlanningCenterPKCE {
    public static func challenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return base64URL(Data(digest))
    }

    public static func verifier(bytes: [UInt8]) -> String {
        base64URL(Data(bytes))
    }

    public static func authorizeURL(clientID: String, redirect: String, state: String, verifier: String) -> URL? {
        var components = URLComponents(string: PlanningCenterAPI.authorizeRoot)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirect),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "services"),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: challenge(for: verifier)),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
        ]
        return components?.url
    }

    public static func tokenForm(code: String, verifier: String, clientID: String, redirect: String) -> String {
        form([
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": redirect,
            "client_id": clientID,
            "code_verifier": verifier,
        ])
    }

    public static func refreshForm(refreshToken: String, clientID: String) -> String {
        form([
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": clientID,
        ])
    }

    public static func parse(_ data: Data, now: Date) throws -> PlanningCenterToken {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let access = json["access_token"] as? String, !access.isEmpty,
              let refresh = json["refresh_token"] as? String, !refresh.isEmpty else {
            throw PlanningCenterOAuthError.badToken
        }
        let expires = json["expires_in"] as? Double ?? Double(json["expires_in"] as? Int ?? 7200)
        return PlanningCenterToken(accessToken: access, refreshToken: refresh, expiresAt: now.addingTimeInterval(expires))
    }

    /// Refreshes only when the token is due. `fetch` is injected so tests never contact Planning Center.
    public static func refreshIfNeeded(_ token: PlanningCenterToken, clientID: String, now: Date, fetch: (String) throws -> Data) throws -> PlanningCenterToken {
        guard token.needsRefresh(at: now) else { return token }
        let body = try fetch(refreshForm(refreshToken: token.refreshToken, clientID: clientID))
        return try parse(body, now: now)
    }

    private static func form(_ fields: [String: String]) -> String {
        fields.keys.sorted().map { key in
            "\(urlEncode(key))=\(urlEncode(fields[key] ?? ""))"
        }.joined(separator: "&")
    }

    private static func urlEncode(_ value: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

public enum PlanningCenterOAuthError: Error, Equatable {
    case badToken
    case keychain(Int)
}

public final class KeychainPlanningCenterStore: PlanningCenterTokenStore {
    public let service: String
    public init(service: String = "com.quincyowen.presentation.planning-center.oauth") {
        self.service = service
    }

    public func save(_ token: PlanningCenterToken) throws {
        let data = try JSONEncoder().encode(token)
        try clear()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "default",
            kSecValueData as String: data,
            kSecUseAuthenticationUI as String: kSecUseAuthenticationUIFail,
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw PlanningCenterOAuthError.keychain(Int(status)) }
    }

    public func load() throws -> PlanningCenterToken? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "default",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecUseAuthenticationUI as String: kSecUseAuthenticationUIFail,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else {
            throw PlanningCenterOAuthError.keychain(Int(status))
        }
        return try JSONDecoder().decode(PlanningCenterToken.self, from: data)
    }

    public func clear() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "default",
            kSecUseAuthenticationUI as String: kSecUseAuthenticationUIFail,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw PlanningCenterOAuthError.keychain(Int(status))
        }
    }
}
