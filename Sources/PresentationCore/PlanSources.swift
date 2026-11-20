import Foundation

public protocol PlanSource {
    var identifier: String { get }
    var displayName: String { get }
    func describe() -> String
}

public struct PlanningAppSource: PlanSource {
    public var identifier: String { "planning-app" }
    public var displayName: String { "Planning App" }
    public var baseURL: String

    public init(baseURL: String) { self.baseURL = baseURL }

    public func describe() -> String {
        baseURL.isEmpty ? "Set the Planning App address. The last download stays on disk for Sunday." : baseURL
    }

    public func exportURL(updatedSince: String?) -> URL? {
        guard var components = URLComponents(string: baseURL),
              components.scheme == "http" || components.scheme == "https",
              let host = components.host, !host.isEmpty else { return nil }
        var path = components.path
        if !path.hasPrefix("/") { path = "/" + path }
        if path == "/" {
            path = "/v1/export"
        } else if !path.hasSuffix("/v1/export") {
            let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            path = "/" + trimmed + "/v1/export"
        }
        components.path = path
        if let updatedSince, !updatedSince.isEmpty {
            components.queryItems = [URLQueryItem(name: "updated_since", value: updatedSince)]
        }
        return components.url
    }
}

public struct PlanningCenterCredentials: Codable, Equatable {
    public var clientID: String
    public var clientSecret: String
    public var accessToken: String?
    public var refreshToken: String?
    public init(clientID: String, clientSecret: String, accessToken: String? = nil, refreshToken: String? = nil) {
        self.clientID = clientID
        self.clientSecret = clientSecret
        self.accessToken = accessToken
        self.refreshToken = refreshToken
    }
}

public enum PlanningCenterAPI {
    public static let authorizeRoot = "https://api.planningcenteronline.com/oauth/authorize"
    public static let tokenRoot = "https://api.planningcenteronline.com/oauth/token"
    public static let servicesRoot = "https://api.planningcenteronline.com/services/v2"
    public static let redirectURI = "http://127.0.0.1:53682/oauth/callback"

    public static func authorizeURL(clientID: String, state: String) -> URL? {
        var components = URLComponents(string: authorizeRoot)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "services"),
            URLQueryItem(name: "state", value: state),
        ]
        return components?.url
    }

    /// Maps an official Services API payload (service types are not required) into our bundle shape.
    public static func bundle(planTitle: String, itemsPayload: [String: Any], included: [[String: Any]] = []) -> [String: Any] {
        let includedSongs = Dictionary(uniqueKeysWithValues: included.compactMap { row -> (String, [String: Any])? in
            guard (row["type"] as? String) == "Song" || (row["type"] as? String) == "Arrangement", let id = row["id"] as? String else { return nil }
            return (id, row["attributes"] as? [String: Any] ?? [:])
        })
        let rows = itemsPayload["data"] as? [[String: Any]] ?? []
        var songs: [[String: Any]] = []
        var items: [[String: Any]] = []
        for (offset, row) in rows.enumerated() {
            let attributes = row["attributes"] as? [String: Any] ?? [:]
            let relationships = row["relationships"] as? [String: Any] ?? [:]
            let kind = (attributes["item_type"] as? String ?? "item").lowercased()
            let title = attributes["title"] as? String ?? "Item"
            let itemID = row["id"] as? String ?? UUID().uuidString
            var item: [String: Any] = [
                "id": itemID,
                "title": title,
                "position": offset + 1,
                "updated_at": attributes["updated_at"] as? String ?? "",
            ]
            if kind == "song" {
                let songRel = ((relationships["song"] as? [String: Any])?["data"] as? [String: Any])?["id"] as? String
                let arrangementRel = ((relationships["arrangement"] as? [String: Any])?["data"] as? [String: Any])?["id"] as? String
                let songID = songRel ?? "pco-song-\(itemID)"
                let arrangementID = arrangementRel ?? "pco-arrangement-\(itemID)"
                let arrangement = includedSongs[arrangementID] ?? [:]
                let songAttr = includedSongs[songID] ?? [:]
                let chart = arrangement["chord_chart"] as? String ?? arrangement["lyrics"] as? String ?? attributes["description"] as? String ?? title
                item["type"] = "song"
                item["song_id"] = songID
                item["arrangement_id"] = arrangementID
                songs.append([
                    "id": songID,
                    "title": songAttr["title"] as? String ?? title,
                    "arrangements": [[
                        "id": arrangementID,
                        "name": arrangement["name"] as? String ?? "Planning Center",
                        "chart_format": "pco_inline",
                        "chart_text": chart,
                    ]],
                ])
            } else if kind == "header" {
                item["type"] = "header"
            } else {
                item["type"] = "other"
            }
            items.append(item)
        }
        return [
            "schema_version": "0.2.0",
            "organization": ["name": "Planning Center"],
            "songs": songs,
            "plans": [["id": "pco-plan", "title": planTitle, "items": items]],
        ]
    }
}

public struct PlanningCenterSource: PlanSource {
    public var identifier: String { "planning-center" }
    public var displayName: String { "Planning Center Services" }
    public var credentials: PlanningCenterCredentials
    public func describe() -> String {
        credentials.accessToken == nil ? "Connect with Planning Center (official Services API)." : "Connected to Planning Center Services."
    }
}

public struct SubsplashSource: PlanSource {
    public var identifier: String { "subsplash" }
    public var displayName: String { "Subsplash" }
    public func describe() -> String {
        "Subsplash stays unavailable until its public plan API is confirmed."
    }
}

public enum PlanSourceRegistry {
    public static func all(planningAppURL: String, planningCenter: PlanningCenterCredentials) -> [any PlanSource] {
        [PlanningAppSource(baseURL: planningAppURL), PlanningCenterSource(credentials: planningCenter), SubsplashSource()]
    }
}
