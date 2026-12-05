import Foundation

// Written by the Mac worker (pa15-swift-macro-timeline).
public struct MacroStep: Equatable {
    public var action: String
    public var delay: Double

    public init(action: String, delay: Double) {
        self.action = action
        self.delay = delay
    }
}

public struct MacroFire: Equatable {
    public var action: String
    public var at: Double

    public init(action: String, at: Double) {
        self.action = action
        self.at = at
    }
}

public enum MacroTimeline {
    public static func fires(_ steps: [MacroStep]) -> [MacroFire] {
        var t = 0.0
        var result: [MacroFire] = []
        
        for step in steps {
            t += max(step.delay, 0)
            let action = step.action.trimmingCharacters(in: .whitespacesAndNewlines)
            if !action.isEmpty {
                result.append(MacroFire(action: action, at: t))
            }
        }
        
        return result
    }

    public static func total(_ steps: [MacroStep]) -> Double {
        return steps.reduce(0) { $0 + max($1.delay, 0) }
    }
}
