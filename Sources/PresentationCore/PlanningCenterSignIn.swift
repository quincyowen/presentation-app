import Foundation

public struct PlanningCenterPlanChoice: Equatable, Identifiable {
    public var id: String
    public var title: String

    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

public enum PlanningCenterSignInError: Error, Equatable {
    case badCallback
    case stateMismatch
}

/// Sign-in steps that do not open a browser or call Planning Center.
public enum PlanningCenterSignIn {
    public static let callbackScheme = "presentation"
    public static let clientID = "presentation-prototype"

    public static func begin(state: String, verifier: String) -> URL? {
        PlanningCenterPKCE.authorizeURL(
            clientID: clientID,
            redirect: "\(callbackScheme)://oauth",
            state: state,
            verifier: verifier
        )
    }

    public static func code(from url: URL, expectedState: String) throws -> String {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let state = items.first { $0.name == "state" }?.value ?? ""
        guard state == expectedState else { throw PlanningCenterSignInError.stateMismatch }
        let code = items.first { $0.name == "code" }?.value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let schemeOK = url.scheme == callbackScheme || (url.scheme == "http" && url.host == "127.0.0.1")
        guard schemeOK, !code.isEmpty else { throw PlanningCenterSignInError.badCallback }
        return code
    }

    public static func plans(in fixture: [String: Any]) -> [PlanningCenterPlanChoice] {
        let rows = fixture["plans"] as? [[String: Any]] ?? []
        return rows.compactMap { row in
            guard let title = row["title"] as? String, !title.isEmpty else { return nil }
            let id = row["id"] as? String ?? title
            return PlanningCenterPlanChoice(id: id, title: title)
        }
    }

    public static func samplePlans() -> [PlanningCenterPlanChoice] {
        plans(in: PlanningCenterImport.offlineFixture(plan: "Offline Sunday"))
    }

    /// Body for the existing offline import route. No network request is built.
    public static func importBody(planTitle: String) -> [String: Any] {
        ["plan": planTitle]
    }

    public static func finish(callback: URL, expectedState: String, fixtureToken: Data, store: PlanningCenterTokenStore, now: Date) throws -> PlanningCenterToken {
        _ = try code(from: callback, expectedState: expectedState)
        let token = try PlanningCenterPKCE.parse(fixtureToken, now: now)
        try store.save(token)
        return token
    }
}
