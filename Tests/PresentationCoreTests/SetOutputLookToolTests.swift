import XCTest
@testable import PresentationCore

final class SetOutputLookToolTests: XCTestCase {
    func testLookRequest() {
        XCTAssertEqual(SetOutputLookTool.requests(["output": " 6f9619ff-8b86-d011-b42d-00c04fc964ff ", "look": " Lower third "]), .success([APIRequest(method: "POST", path: "/v1/outputs/6F9619FF-8B86-D011-B42D-00C04FC964FF/preset", body: ["name": "Lower third"])]))
        XCTAssertEqual(SetOutputLookTool.requests(["output": "6F9619FF-8B86-D011-B42D-00C04FC964FF"]), .success([APIRequest(method: "POST", path: "/v1/outputs/6F9619FF-8B86-D011-B42D-00C04FC964FF/preset", body: ["name": "Audience"])]))
    }

    func testBadOutputIsRejected() {
        XCTAssertEqual(SetOutputLookTool.requests(["output": "nope", "look": "Audience"]), .failure(MCPToolError(message: "output must be an output id")))
        XCTAssertEqual(SetOutputLookTool.requests([:]), .failure(MCPToolError(message: "output must be an output id")))
    }
}
