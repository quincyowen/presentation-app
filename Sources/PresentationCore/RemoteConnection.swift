import Foundation

// Written by the PC worker (pa11-swift-remote-connection-state).
public enum RemoteConnectionState: Equatable {
    case disconnected, connecting, connected, reconnecting
}

public enum RemoteConnectionEvent: Equatable {
    case connect, succeeded, failed, lost, disconnect
}

public enum RemoteConnection {
    public static func next(_ state: RemoteConnectionState, _ event: RemoteConnectionEvent) -> RemoteConnectionState {
        switch (state, event) {
        case (_, .disconnect):
            return .disconnected
        case (.disconnected, .connect):
            return .connecting
        case (.connecting, .succeeded), (.reconnecting, .succeeded):
            return .connected
        case (.connecting, .failed):
            return .disconnected
        case (.connected, .lost):
            return .reconnecting
        default:
            return state
        }
    }
}
