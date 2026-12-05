import XCTest
@testable import PresentationCore

final class CompanionActionMapTests: XCTestCase {
    func testTransportAndClear() {
        XCTAssertEqual(CompanionActionMap.request(action: "Next", options: [:]), APIRequest(method: "POST", path: "/v1/next"))
        XCTAssertEqual(CompanionActionMap.request(action: " previous ", options: [:]), APIRequest(method: "POST", path: "/v1/previous"))
        XCTAssertEqual(CompanionActionMap.request(action: "go", options: [:]), APIRequest(method: "POST", path: "/v1/go"))
        XCTAssertEqual(CompanionActionMap.request(action: "clear", options: [:]), APIRequest(method: "POST", path: "/v1/clear"))
        XCTAssertEqual(CompanionActionMap.request(action: "clear", options: ["layer": " lowerThird "]), APIRequest(method: "POST", path: "/v1/layers/lowerThird/clear"))
        XCTAssertNil(CompanionActionMap.request(action: "clear", options: ["layer": "bogus"]))
        XCTAssertNil(CompanionActionMap.request(action: "dance", options: [:]))
    }

    func testCuesAndPresets() {
        XCTAssertEqual(CompanionActionMap.request(action: "fire_cue", options: ["id": "walkin"]), APIRequest(method: "POST", path: "/v1/cues/walkin/fire"))
        XCTAssertNil(CompanionActionMap.request(action: "fire_cue", options: ["id": "../x"]))
        XCTAssertEqual(CompanionActionMap.request(action: "preset", options: ["output": "stage-1", "preset": " Lyrics "]), APIRequest(method: "POST", path: "/v1/outputs/stage-1/preset", body: ["name": "Lyrics"]))
        XCTAssertNil(CompanionActionMap.request(action: "preset", options: ["output": "a/b", "preset": "x"]))
        XCTAssertNil(CompanionActionMap.request(action: "preset", options: ["output": "stage"]))
    }
}
