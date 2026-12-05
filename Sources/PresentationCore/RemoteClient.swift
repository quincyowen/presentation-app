import Foundation

public struct RemoteExchange: Equatable {
    public var status: Int
    public var data: Data
    public init(status: Int, data: Data) {
        self.status = status
        self.data = data
    }
}

/// Talks to a Presentation control API using the round-11 remote pieces.
/// The transport is injected so tests can hit ControlServer in-process.
public struct RemoteClient {
    public var endpoint: RemoteEndpoint
    public private(set) var state: RemoteConnectionState
    public private(set) var failures: Int
    public var send: (URL, String, Data?, String?) -> RemoteExchange

    public init(endpoint: RemoteEndpoint, send: @escaping (URL, String, Data?, String?) -> RemoteExchange) {
        self.endpoint = endpoint
        self.state = .disconnected
        self.failures = 0
        self.send = send
    }

    public var retryDelay: Double { RemoteRetry.delay(afterFailures: failures) }

    public mutating func next() -> Result<JSONValue, RemoteError> {
        call(APIRequest(method: "POST", path: "/v1/next"))
    }

    public mutating func back() -> Result<JSONValue, RemoteError> {
        call(APIRequest(method: "POST", path: "/v1/previous"))
    }

    public mutating func clear() -> Result<JSONValue, RemoteError> {
        call(APIRequest(method: "POST", path: "/v1/clear"))
    }

    public mutating func live() -> Result<JSONValue, RemoteError> {
        call(APIRequest(method: "GET", path: "/v1/live"))
    }

    public mutating func call(_ request: APIRequest) -> Result<JSONValue, RemoteError> {
        if endpoint.token != nil {
            guard PairingToken.isWellFormed(endpoint.token), RemoteAuth.header(token: endpoint.token) != nil else {
                state = RemoteConnection.next(state, .failed)
                return .failure(.unauthorized)
            }
        }
        guard let url = RemoteURLs.url(endpoint: endpoint, path: request.path) else {
            state = RemoteConnection.next(state, .failed)
            return .failure(.badResponse)
        }
        if state == .disconnected {
            state = RemoteConnection.next(state, .connect)
        }
        let authorization = RemoteAuth.header(token: endpoint.token)
        let body = request.body?.jsonData()
        let exchange = send(url, request.method, body, authorization)
        let decoded = RemoteResponse.decode(status: exchange.status, data: exchange.data)
        switch decoded {
        case .success:
            failures = 0
            state = RemoteConnection.next(state, .succeeded)
        case .failure:
            failures += 1
            state = RemoteConnection.next(state, state == .connected ? .lost : .failed)
        }
        return decoded
    }
}
