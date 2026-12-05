import Foundation

// Written by the PC worker (pa11-swift-remote-url).
public enum RemoteURLs {
    public static func url(endpoint: RemoteEndpoint, path: String, query: [String: String] = [:]) -> URL? {
        let trimmedHost = endpoint.host.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedHost.isEmpty || trimmedHost.contains(where: { $0 == " " || $0 == "/" || $0 == ":" }) {
            return nil
        }
        if !(1...65535).contains(endpoint.port) || !path.hasPrefix("/") {
            return nil
        }
        
        var components = URLComponents()
        components.scheme = "http"
        components.host = trimmedHost
        components.port = endpoint.port
        components.path = path
        
        if !query.isEmpty {
            components.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        
        return components.url
    }
}
