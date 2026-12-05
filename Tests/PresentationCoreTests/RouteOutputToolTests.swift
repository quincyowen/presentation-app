import XCTest
@testable import PresentationCore

final class RouteOutputToolTests: XCTestCase {
    func testDisplayAndNDIRoutes() {
        XCTAssertEqual(RouteOutputTool.requests(["output": "6f9619ff-8b86-d011-b42d-00c04fc964ff", "display": " D-1 "]), .success([APIRequest(method: "POST", path: "/v1/outputs/6F9619FF-8B86-D011-B42D-00C04FC964FF/route", body: ["displayUUID": "D-1"])]))
        XCTAssertEqual(RouteOutputTool.requests(["output": "6F9619FF-8B86-D011-B42D-00C04FC964FF", "ndi_source": "Stage", "ndi_groups": " Church "]), .success([APIRequest(method: "POST", path: "/v1/outputs/6F9619FF-8B86-D011-B42D-00C04FC964FF/route", body: ["ndiSourceName": "Stage", "ndiGroups": "Church"])]))
    }

    func testNeedsExactlyOneTarget() {
        let id = "6F9619FF-8B86-D011-B42D-00C04FC964FF"
        XCTAssertEqual(RouteOutputTool.requests(["output": .string(id)]), .failure(MCPToolError(message: "give either display or ndi_source")))
        XCTAssertEqual(RouteOutputTool.requests(["output": .string(id), "display": "D-1", "ndi_source": "Stage"]), .failure(MCPToolError(message: "give either display or ndi_source")))
        XCTAssertEqual(RouteOutputTool.requests(["display": "D-1"]), .failure(MCPToolError(message: "output must be an output id")))
    }
}
