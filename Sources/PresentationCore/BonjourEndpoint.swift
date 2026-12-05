import Foundation

// Written by the PC worker (pa11-swift-bonjour-endpoint).
public enum BonjourEndpoint {
    public static func make(from service: BonjourService, token: String?) -> RemoteEndpoint? {
        // Rule 1: Return nil unless service.txt["app"] == "presentation"
        guard let app = service.txt["app"], app == "presentation" else {
            return nil
        }
        
        // Rule 2: host = service.host trimmed with .whitespacesAndNewlines, 
        // and ONE trailing "." removed if present. Return nil if host is empty 
        // or service.port is not in 1...65535.
        let host = service.host.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanHost = host.hasSuffix(".") ? String(host.dropLast()) : host
        
        guard !cleanHost.isEmpty, (1...65535).contains(service.port) else {
            return nil
        }
        
        // Rule 3: cleanToken = token (nil counts as "") trimmed with .whitespacesAndNewlines;
        // the endpoint's token is nil when cleanToken is empty, otherwise cleanToken.
        let cleanToken = (token ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let endpointToken = cleanToken.isEmpty ? nil : cleanToken
        
        // Rule 4: Return RemoteEndpoint(host: host, port: service.port, token: that token).
        return RemoteEndpoint(host: cleanHost, port: service.port, token: endpointToken)
    }
}
