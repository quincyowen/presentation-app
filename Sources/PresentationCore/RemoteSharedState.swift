import Foundation

// Written by the Mac worker (pa15-swift-remote-shared-state).
public struct RemoteSharedState: Equatable {
    public var itemTitle: String
    public var slideIndex: Int
    public var slideCount: Int
    public var revision: Int

    public init(itemTitle: String, slideIndex: Int, slideCount: Int, revision: Int) {
        self.itemTitle = itemTitle
        self.slideIndex = slideIndex
        self.slideCount = slideCount
        self.revision = revision
    }
}

public enum RemoteStateMerge {
    public static func apply(_ current: RemoteSharedState?, incoming: RemoteSharedState) -> RemoteSharedState? {
        guard let current = current else {
            return incoming
        }
        return incoming.revision > current.revision ? incoming : nil
    }

    public static func progressText(_ state: RemoteSharedState?) -> String {
        guard let s = state, s.slideCount > 0 else {
            return "No slides"
        }
        
        let i = min(max(s.slideIndex, 0), s.slideCount - 1)
        let slideText = "Slide \(i + 1) of \(s.slideCount)"
        
        let title = s.itemTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty {
            return "\(title) · \(slideText)"
        }
        
        return slideText
    }
}
