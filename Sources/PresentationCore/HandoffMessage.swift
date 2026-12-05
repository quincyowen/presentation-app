import Foundation

// Written by the PC worker (pa11-swift-handoff-message).
public enum HandoffMessage {
    public static func text(lostName: String, targetName: String?, layers: [LayerKind]) -> String {
        let lost = lostName.trimmingCharacters(in: .whitespacesAndNewlines)
        let target = targetName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        if target.isEmpty {
            return "\(lost) lost. No backup output is available."
        }
        
        let layerTitles = layers.map { $0.title.lowercased() }
        
        let list: String
        switch layerTitles.count {
        case 0:
            list = "nothing"
        case 1:
            list = layerTitles[0]
        case 2:
            list = "\(layerTitles[0]) and \(layerTitles[1])"
        default:
            let prefix = layerTitles.dropLast().joined(separator: ", ")
            list = "\(prefix) and \(layerTitles.last!)"
        }
        
        return "\(lost) lost. \(target) is now showing \(list)."
    }
}
