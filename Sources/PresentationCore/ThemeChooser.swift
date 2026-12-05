import Foundation

// Written by the Mac worker (pa14-swift-theme-chooser).
public struct ThemeRule: Equatable {
    public var itemType: String
    public var output: String
    public var theme: String

    public init(itemType: String, output: String, theme: String) {
        self.itemType = itemType
        self.output = output
        self.theme = theme
    }
}

public enum ThemeChooser {
    public static func theme(itemType: String, output: String, rules: [ThemeRule]) -> String? {
        let t = norm(itemType)
        let o = norm(output)
        var bestRank = 99
        var best: String? = nil
        
        for rule in rules {
            let rt = norm(rule.itemType)
            let ro = norm(rule.output)
            
            let typeEqual = rt == t
            let outEqual = ro == o
            
            if (typeEqual || rt == "*") && (outEqual || ro == "*") {
                let rank = typeEqual && outEqual ? 0 : (typeEqual ? 1 : (outEqual ? 2 : 3))
                
                if rank < bestRank {
                    bestRank = rank
                    best = rule.theme
                }
            }
        }
        
        return best
    }
    
    private static func norm(_ s: String) -> String {
        return s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
