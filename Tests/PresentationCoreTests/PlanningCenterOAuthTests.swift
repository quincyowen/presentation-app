import XCTest
@testable import PresentationCore

final class PlanningCenterOAuthTests: XCTestCase {
    func testPKCEMatchesThePublishedVectorAndStaysOutOfTheURL() throws {
        let verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        XCTAssertEqual(PlanningCenterPKCE.challenge(for: verifier), "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        let url = try XCTUnwrap(PlanningCenterPKCE.authorizeURL(clientID: "client", redirect: PlanningCenterAPI.redirectURI, state: "state-1", verifier: verifier))
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first { $0.name == "code_challenge" }?.value, "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        XCTAssertEqual(items.first { $0.name == "code_challenge_method" }?.value, "S256")
        XCTAssertNil(items.first { $0.name == "code_verifier" })
        XCTAssertFalse(url.absoluteString.contains(verifier))
    }

    func testRefreshUsesAFixtureAndSkipsTheNetworkWhenTheTokenIsFresh() throws {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let fresh = PlanningCenterToken(accessToken: "access", refreshToken: "refresh", expiresAt: now.addingTimeInterval(3600))
        var calls = 0
        let kept = try PlanningCenterPKCE.refreshIfNeeded(fresh, clientID: "client", now: now) { _ in
            calls += 1
            return Data()
        }
        XCTAssertEqual(kept, fresh)
        XCTAssertEqual(calls, 0)

        let expired = PlanningCenterToken(accessToken: "old", refreshToken: "refresh", expiresAt: now.addingTimeInterval(10))
        let fixture = Data(#"{"access_token":"new-access","refresh_token":"new-refresh","expires_in":7200}"#.utf8)
        let renewed = try PlanningCenterPKCE.refreshIfNeeded(expired, clientID: "client", now: now) { form in
            XCTAssertTrue(form.contains("grant_type=refresh_token"))
            XCTAssertTrue(form.contains("refresh_token=refresh"))
            XCTAssertFalse(form.contains("https://"))
            return fixture
        }
        XCTAssertEqual(renewed.accessToken, "new-access")
        XCTAssertEqual(renewed.refreshToken, "new-refresh")
        XCTAssertEqual(renewed.expiresAt, now.addingTimeInterval(7200))

        let store = MemoryPlanningCenterStore()
        try store.save(renewed)
        XCTAssertEqual(try store.load(), renewed)
        try store.clear()
        XCTAssertNil(try store.load())
    }

    func testKeychainStoreRoundTripDoesNotPrompt() throws {
        let store = KeychainPlanningCenterStore(service: "com.quincyowen.presentation.planning-center.oauth.test")
        defer { try? store.clear() }
        let token = PlanningCenterToken(accessToken: "fixture-access", refreshToken: "fixture-refresh", expiresAt: Date(timeIntervalSince1970: 1_800_000_000))
        do {
            try store.save(token)
        } catch PlanningCenterOAuthError.keychain {
            throw XCTSkip("The login keychain refused a silent write.")
        }
        XCTAssertEqual(try store.load(), token)
        try store.clear()
        XCTAssertNil(try store.load())
    }

    func testATokenBodyWithoutARefreshTokenIsRefused() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertThrowsError(try PlanningCenterPKCE.parse(Data(#"{"access_token":"only"}"#.utf8), now: now)) { error in
            XCTAssertEqual(error as? PlanningCenterOAuthError, .badToken)
        }
        let form = PlanningCenterPKCE.tokenForm(code: "fixture-code", verifier: "verifier", clientID: "client", redirect: "presentation://oauth")
        XCTAssertTrue(form.contains("grant_type=authorization_code"))
        XCTAssertTrue(form.contains("code_verifier=verifier"))
        XCTAssertFalse(form.contains("https://"))
    }
}
