import Foundation

// Written by the PC worker (pa11-swift-handoff-state).
public enum HandoffState: Equatable {
    case online, lost, handedOff, restoring
}

public enum HandoffEvent: Equatable {
    case deviceLost, deviceBack, handedOff, restored
}

public enum HandoffStates {
    public static func next(_ state: HandoffState, _ event: HandoffEvent) -> HandoffState {
        switch (state, event) {
        case (.online, .deviceLost):
            return .lost
        case (.lost, .handedOff):
            return .handedOff
        case (.lost, .deviceBack):
            return .online
        case (.handedOff, .deviceBack):
            return .restoring
        case (.restoring, .restored):
            return .online
        case (.restoring, .deviceLost):
            return .handedOff
        default:
            return state
        }
    }
}
