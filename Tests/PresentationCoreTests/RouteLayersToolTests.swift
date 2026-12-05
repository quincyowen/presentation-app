import XCTest
@testable import PresentationCore

final class RouteLayersToolTests: XCTestCase {
    func testLayersAreCleanedAndOrdered() {
        let id = "6F9619FF-8B86-D011-B42D-00C04FC964FF"
        XCTAssertEqual(RouteLayersTool.requests(["output": .string(id), "layers": ["Lower third", "slide", "SLIDE"]]), .success([APIRequest(method: "POST", path: "/v1/outputs/" + id + "/layers", body: ["layers": ["slide", "lowerThird"]])]))
    }

    func testBadInputsAreRejected() {
        let id = "6F9619FF-8B86-D011-B42D-00C04FC964FF"
        XCTAssertEqual(RouteLayersTool.requests(["output": .string(id), "layers": ["slide", "banana"]]), .failure(MCPToolError(message: "unknown layer 'banana'")))
        XCTAssertEqual(RouteLayersTool.requests(["output": .string(id), "layers": []]), .failure(MCPToolError(message: "layers must list at least one layer")))
        XCTAssertEqual(RouteLayersTool.requests(["layers": ["slide"]]), .failure(MCPToolError(message: "output must be an output id")))
    }
}
