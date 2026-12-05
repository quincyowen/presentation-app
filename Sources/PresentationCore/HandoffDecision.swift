import Foundation

// Written by the Mac worker (pa13-swift-handoff-decision).
public enum HandoffAction: Equatable {
    case none
    case ask(String)
    case handOff(HandoffPlan)
}

public enum HandoffDecision {
    public static func decide(policy: HandoffPolicy, plan: HandoffPlan?, ready: Bool) -> HandoffAction {
        guard policy != .off, let plan = plan, ready else { return .none }
        
        switch policy {
        case .ask:
            return .ask(HandoffMessage.text(lostName: plan.lostName, targetName: plan.targetName, layers: plan.layers))
        case .auto:
            return .handOff(plan)
        case .off:
            return .none
        }
    }
}
