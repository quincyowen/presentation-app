import Foundation

// Written by the Mac worker (pa16-swift-handoff-banner).
public struct HandoffBannerModel: Equatable {
    public var text: String
    public var buttons: [String]
    public var tone: String

    public init(text: String, buttons: [String], tone: String) {
        self.text = text
        self.buttons = buttons
        self.tone = tone
    }
}

public enum HandoffBanner {
    public static func make(lostName: String, targetName: String?, secondsLeft: Int, policy: String) -> HandoffBannerModel {
        let lost = lostName.trimmingCharacters(in: .whitespaces)
        let target = targetName?.trimmingCharacters(in: .whitespaces) ?? ""
        let p = policy.trimmingCharacters(in: .whitespaces).lowercased()
        
        if target.isEmpty {
            return HandoffBannerModel(
                text: "\(lost.isEmpty ? "Output" : lost) is down. No backup output available.",
                buttons: ["Dismiss"],
                tone: "error"
            )
        }
        
        if p == "auto" {
            if secondsLeft > 0 {
                return HandoffBannerModel(
                    text: "\(lost.isEmpty ? "Output" : lost) is down. Moving to \(target) in \(secondsLeft)s.",
                    buttons: ["Cancel"],
                    tone: "warning"
                )
            } else {
                return HandoffBannerModel(
                    text: "\(lost.isEmpty ? "Output" : lost) moved to \(target).",
                    buttons: ["Undo"],
                    tone: "info"
                )
            }
        }
        
        if p == "ask" {
            return HandoffBannerModel(
                text: "\(lost.isEmpty ? "Output" : lost) is down. Move to \(target)?",
                buttons: ["Move", "Ignore"],
                tone: "warning"
            )
        }
        
        return HandoffBannerModel(
            text: "\(lost.isEmpty ? "Output" : lost) is down.",
            buttons: ["Dismiss"],
            tone: "error"
        )
    }
}
