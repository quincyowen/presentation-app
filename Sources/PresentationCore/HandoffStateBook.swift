import Foundation

// Written by the Mac worker (pa13-swift-handoff-state-book).
public struct HandoffStateBook: Equatable {
    public private(set) var states: [String: HandoffState] = [:]

    public init() {}

    public func state(of id: String) -> HandoffState {
        return states[id] ?? .online
    }

    @discardableResult
    public mutating func apply(_ event: HandoffEvent, to id: String) -> HandoffState {
        let currentState = state(of: id)
        let next = HandoffStates.next(currentState, event)
        
        if next == .online {
            states[id] = nil
        } else {
            states[id] = next
        }
        
        return next
    }

    public func ids(in state: HandoffState) -> [String] {
        return states.filter { $0.value == state }.map { $0.key }.sorted()
    }
}
