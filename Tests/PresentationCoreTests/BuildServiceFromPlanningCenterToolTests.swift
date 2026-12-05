import XCTest
@testable import PresentationCore

final class BuildServiceFromPlanningCenterToolTests: XCTestCase {
    func testImportRequestsAreBuilt() {
        let basic = BuildServiceFromPlanningCenterTool.requests(["service_type_id": " 12 ", "plan_id": 345])
        XCTAssertEqual(basic, .success([APIRequest(method: "POST", path: "/v1/sources/planning-center/import", body: ["serviceTypeID": "12", "planID": "345", "linesPerSlide": 2])]))
        let full = BuildServiceFromPlanningCenterTool.requests(["service_type_id": "12", "plan_id": "345", "lines_per_slide": 99, "workspace": " Sunday-Services "])
        XCTAssertEqual(full, .success([
            APIRequest(method: "POST", path: "/v1/workspaces/sunday-services"),
            APIRequest(method: "POST", path: "/v1/sources/planning-center/import", body: ["serviceTypeID": "12", "planID": "345", "linesPerSlide": 8]),
        ]))
    }

    func testBadIDsAreRejected() {
        XCTAssertEqual(BuildServiceFromPlanningCenterTool.requests(["plan_id": "345"]), .failure(MCPToolError(message: "service_type_id must be a number")))
        XCTAssertEqual(BuildServiceFromPlanningCenterTool.requests(["service_type_id": "12", "plan_id": "34x"]), .failure(MCPToolError(message: "plan_id must be a number")))
    }
}
