import XCTest
@testable import PresentationCore

final class PlanningCenterSignInTests: XCTestCase {
    func testCallbackAndFixtureSignInNeverLeaveTheMachine() throws {
        let verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
        let url = try XCTUnwrap(PlanningCenterSignIn.begin(state: "state-1", verifier: verifier))
        XCTAssertEqual(url.host, "api.planningcenteronline.com")
        XCTAssertFalse(url.absoluteString.contains(verifier))

        let callback = try XCTUnwrap(URL(string: "presentation://oauth?code=fixture-code&state=state-1"))
        XCTAssertEqual(try PlanningCenterSignIn.code(from: callback, expectedState: "state-1"), "fixture-code")
        let loopback = try XCTUnwrap(URL(string: "http://127.0.0.1:53682/oauth/callback?code=fixture-code&state=state-1"))
        XCTAssertEqual(try PlanningCenterSignIn.code(from: loopback, expectedState: "state-1"), "fixture-code")
        XCTAssertThrowsError(try PlanningCenterSignIn.code(from: callback, expectedState: "other"))

        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let fixture = Data(#"{"access_token":"fixture-access","refresh_token":"fixture-refresh","expires_in":3600}"#.utf8)
        let store = MemoryPlanningCenterStore()
        let token = try PlanningCenterSignIn.finish(callback: callback, expectedState: "state-1", fixtureToken: fixture, store: store, now: now)
        XCTAssertEqual(try store.load()?.accessToken, "fixture-access")
        XCTAssertEqual(token.expiresAt, now.addingTimeInterval(3600))
    }

    func testPlanPickerImportsThroughTheOfflineRoute() throws {
        let plans = PlanningCenterSignIn.samplePlans()
        XCTAssertEqual(plans.map(\.title), ["Offline Sunday"])
        let body = PlanningCenterSignIn.importBody(planTitle: plans[0].title)
        let loaded = try PlanningCenterImport.load(body: body, linesPerSlide: 2, library: nil)
        XCTAssertEqual(loaded.plan.title, "Offline Sunday")
        XCTAssertGreaterThan(loaded.plan.slides.count, 0)
        XCTAssertFalse(body.keys.contains("url"))
    }

    func testAForeignCallbackIsRefused() throws {
        let foreign = try XCTUnwrap(URL(string: "https://example.com/oauth?code=fixture-code&state=state-1"))
        XCTAssertThrowsError(try PlanningCenterSignIn.code(from: foreign, expectedState: "state-1")) { error in
            XCTAssertEqual(error as? PlanningCenterSignInError, .badCallback)
        }
        let missing = try XCTUnwrap(URL(string: "presentation://oauth?state=state-1"))
        XCTAssertThrowsError(try PlanningCenterSignIn.code(from: missing, expectedState: "state-1"))
    }

    func testThePlanListSkipsABlankTitle() {
        let plans = PlanningCenterSignIn.plans(in: ["plans": [["title": "Sunday", "id": "1"], ["title": ""], ["id": "3"]]])
        XCTAssertEqual(plans.map(\.title), ["Sunday"])
        XCTAssertEqual(PlanningCenterSignIn.importBody(planTitle: "Sunday")["plan"] as? String, "Sunday")
    }
}
