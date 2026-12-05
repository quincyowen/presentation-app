import Foundation

// Written by the PC worker (pa11-swift-build-service-from-planning-center).
public enum BuildServiceFromPlanningCenterTool {
    public static func requests(_ args: [String: JSONValue]) -> Result<[APIRequest], MCPToolError> {
        guard let serviceTypeID = cleanID(args["service_type_id"]) else {
            return .failure(MCPToolError(message: "service_type_id must be a number"))
        }
        guard let planID = cleanID(args["plan_id"]) else {
            return .failure(MCPToolError(message: "plan_id must be a number"))
        }
        let lines = min(8, max(1, args["lines_per_slide"]?.int ?? 2))
        var calls: [APIRequest] = []
        let workspace = (args["workspace"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !workspace.isEmpty {
            calls.append(APIRequest(method: "POST", path: "/v1/workspaces/" + workspace, body: nil))
        }
        calls.append(APIRequest(method: "POST", path: "/v1/sources/planning-center/import", body: ["serviceTypeID": .string(serviceTypeID), "planID": .string(planID), "linesPerSlide": .number(Double(lines))]))
        return .success(calls)
    }

    private static func cleanID(_ value: JSONValue?) -> String? {
        var text: String
        if let s = value?.string {
            text = s.trimmingCharacters(in: .whitespacesAndNewlines)
        } else if let n = value?.int {
            text = String(n)
        } else {
            return nil
        }
        guard !text.isEmpty, text.count <= 12, text.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return text
    }
}
