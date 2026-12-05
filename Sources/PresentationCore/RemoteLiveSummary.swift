import Foundation

// Written by the PC worker (pa11-swift-remote-live-summary).
public struct RemoteLiveSummary: Equatable {
    public var title: String
    public var section: String
    public var position: String
    public var previewTitle: String
    public var clearedLayers: Int

    public init(title: String, section: String, position: String, previewTitle: String, clearedLayers: Int) {
        self.title = title
        self.section = section
        self.position = position
        self.previewTitle = previewTitle
        self.clearedLayers = clearedLayers
    }

    public static func make(from json: JSONValue?) -> RemoteLiveSummary {
        let title = json?["live"]?["title"]?.string ?? ""
        let section = json?["live"]?["section"]?.string ?? ""
        let previewTitle = json?["preview"]?["title"]?.string ?? ""
        
        let liveIndex = json?["liveIndex"]?.int
        let slideCount = json?["slideCount"]?.int
        
        let position = (liveIndex != nil && slideCount != nil && slideCount! > 0 && liveIndex! >= 0) ? 
            "\(liveIndex! + 1) of \(slideCount!)" : ""
        
        let clearedLayers = json?["cleared"]?.array?.count ?? 0
        
        return RemoteLiveSummary(title: title, section: section, position: position, previewTitle: previewTitle, clearedLayers: clearedLayers)
    }
}
