import Foundation

// Written by the PC worker (pa11-swift-remote-macro-fire).
public enum RemoteMacroRequest {
    public static func fire(id: String) -> APIRequest? {
        let clean = id.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Return nil if clean is empty or if any character is not an ASCII letter, digit, "-" or "_"
        guard !clean.isEmpty && 
              clean.unicodeScalars.allSatisfy({ 
                let v = $0.value
                return (v >= 65 && v <= 90) || // A-Z
                       (v >= 97 && v <= 122) || // a-z
                       (v >= 48 && v <= 57) || // 0-9
                       v == 45 ||               // "-"
                       v == 95                  // "_"
              }) else {
            return nil
        }
        
        return APIRequest(method: "POST", path: "/v1/cues/\(clean)/fire")
    }
}
