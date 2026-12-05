import Foundation

// Written by the PC worker (pa11-swift-remote-response-decode).
public enum RemoteResponse {
    public static func decode(status: Int, data: Data) -> Result<JSONValue, RemoteError> {
        if status == 401 || status == 403 {
            return .failure(.unauthorized)
        } else if !(200...299).contains(status) {
            if let json = JSONValue.parse(data), let errorMessage = json["error"]?.string {
                return .failure(.http(status, errorMessage))
            } else {
                return .failure(.http(status, "HTTP \(status)"))
            }
        } else if data.isEmpty {
            return .success(.object([:]))
        } else if let json = JSONValue.parse(data) {
            return .success(json)
        } else {
            return .failure(.badResponse)
        }
    }
}
