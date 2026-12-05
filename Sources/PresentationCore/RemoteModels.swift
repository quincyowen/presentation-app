import Foundation

/// Where the Remote app finds the control API.
public struct RemoteEndpoint: Equatable {
    public var host: String
    public var port: Int
    public var token: String?

    public init(host: String, port: Int, token: String? = nil) {
        self.host = host
        self.port = port
        self.token = token
    }
}

public enum RemoteError: Error, Equatable {
    case unauthorized
    case http(Int, String)
    case badResponse
}

/// One Bonjour (mDNS) service found on the network.
public struct BonjourService: Equatable {
    public var name: String
    public var type: String
    public var domain: String
    public var host: String
    public var port: Int
    public var txt: [String: String]

    public init(name: String, type: String = "_presentation._tcp", domain: String = "local.", host: String = "", port: Int = 0, txt: [String: String] = [:]) {
        self.name = name
        self.type = type
        self.domain = domain
        self.host = host
        self.port = port
        self.txt = txt
    }
}
