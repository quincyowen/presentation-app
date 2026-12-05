import Foundation

// Written by the Mac worker (pa15-swift-companion-action-map).
public enum CompanionActionMap {
    public static func request(action: String, options: [String: String]) -> APIRequest? {
        let a = action.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        func opt(_ key: String) -> String {
            return (options[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        
        switch a {
        case "next":
            return APIRequest(method: "POST", path: "/v1/next")
        case "previous":
            return APIRequest(method: "POST", path: "/v1/previous")
        case "go":
            return APIRequest(method: "POST", path: "/v1/go")
        case "clear":
            let layer = opt("layer")
            if layer.isEmpty {
                return APIRequest(method: "POST", path: "/v1/clear")
            } else if let layerKind = LayerKind(rawValue: layer) {
                return APIRequest(method: "POST", path: "/v1/layers/\(layerKind.rawValue)/clear")
            } else {
                return nil
            }
        case "fire_cue":
            return RemoteMacroRequest.fire(id: opt("id"))
        case "preset":
            let output = opt("output")
            let name = opt("preset")
            
            // Check if output is non-empty and contains only valid ASCII characters
            guard !output.isEmpty && output.unicodeScalars.allSatisfy({
                ($0.value >= 65 && $0.value <= 90) || // A-Z
                ($0.value >= 97 && $0.value <= 122) || // a-z
                ($0.value >= 48 && $0.value <= 57) || // 0-9
                $0.value == 45 || // -
                $0.value == 95 // _
            }) else {
                return nil
            }
            
            // Check if name is non-empty
            guard !name.isEmpty else {
                return nil
            }
            
            return APIRequest(method: "POST", path: "/v1/outputs/\(output)/preset", body: .object(["name": .string(name)]))
        default:
            return nil
        }
    }
}
