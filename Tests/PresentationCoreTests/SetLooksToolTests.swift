import XCTest
@testable import PresentationCore

final class SetLooksToolTests: XCTestCase {
    func testEveryOutputGetsALook() {
        let result = SetLooksTool.requests(["looks": [["output": "6F9619FF-8B86-D011-B42D-00C04FC964FF", "look": "Lobby"], ["output": "7f9619ff-8b86-d011-b42d-00c04fc964ff"]]])
        XCTAssertEqual(result, .success([
            APIRequest(method: "POST", path: "/v1/outputs/6F9619FF-8B86-D011-B42D-00C04FC964FF/preset", body: ["name": "Lobby"]),
            APIRequest(method: "POST", path: "/v1/outputs/7F9619FF-8B86-D011-B42D-00C04FC964FF/preset", body: ["name": "Audience"]),
        ]))
    }

    func testEmptyAndBadEntriesAreRejected() {
        XCTAssertEqual(SetLooksTool.requests([:]), .failure(MCPToolError(message: "looks must list at least one output")))
        XCTAssertEqual(SetLooksTool.requests(["looks": []]), .failure(MCPToolError(message: "looks must list at least one output")))
        XCTAssertEqual(SetLooksTool.requests(["looks": [["output": "6F9619FF-8B86-D011-B42D-00C04FC964FF"], ["output": "bad"]]]), .failure(MCPToolError(message: "looks[1]: output must be an output id")))
    }
}
