import Foundation

// Stub for the PC worker: replace the bodies of parse and display. The API is final.
public struct NDIAddress: Equatable {
    public var host: String
    public var port: Int?

    public init(host: String, port: Int?) {
        self.host = host
        self.port = port
    }

    public static func parse(_ text: String) -> NDIAddress? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let parts = trimmed.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        if parts.count > 2 {
            return nil
        }
        
        let host = parts[0]
        if host.isEmpty || !host.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == ".") }) {
            return nil
        }
        
        if host.allSatisfy({ $0.isNumber || $0 == "." }) {
            let octets = host.split(separator: ".", omittingEmptySubsequences: false)
            if octets.count != 4 || !octets.allSatisfy({ Int($0) != nil && Int($0)! >= 0 && Int($0)! <= 255 }) {
                return nil
            }
        }
        
        var port: Int? = nil
        if parts.count == 2 {
            let p = parts[1]
            if p.isEmpty || !p.allSatisfy({ $0.isNumber }) {
                return nil
            }
            if let portValue = Int(p), portValue >= 1 && portValue <= 65535 {
                port = portValue
            } else {
                return nil
            }
        }
        
        return NDIAddress(host: host, port: port)
    }

    public var display: String {
        if let port {
            return "\(host):\(port)"
        } else {
            return host
        }
    }
}
