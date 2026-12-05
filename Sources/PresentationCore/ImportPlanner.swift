import Foundation

// Written by the Mac worker (pa16-swift-import-planner).
public struct ImportPlan: Equatable {
    public var kind: String
    public var slides: Int
    public var warning: String?

    public init(kind: String, slides: Int, warning: String?) {
        self.kind = kind
        self.slides = slides
        self.warning = warning
    }
}

public enum ImportPlanner {
    public static func plan(fileName: String, pageCount: Int?) -> ImportPlan {
        let ext = (fileName as NSString).pathExtension.lowercased()
        let kind: String
        
        switch ext {
        case "key":
            kind = "keynote"
        case "ppt", "pptx":
            kind = "powerpoint"
        case "pdf":
            kind = "pdf"
        case "png", "jpg", "jpeg", "heic":
            kind = "image"
        default:
            kind = "unsupported"
        }
        
        let isDocument = kind == "keynote" || kind == "powerpoint" || kind == "pdf"
        let slides: Int
        
        if isDocument {
            slides = max(pageCount ?? 0, 0)
        } else if kind == "image" {
            slides = 1
        } else {
            slides = 0
        }
        
        var warning: String?
        
        if kind == "unsupported" && ext.isEmpty {
            warning = "Can't import files without an extension"
        } else if kind == "unsupported" {
            warning = "Can't import .\(ext) files"
        } else if isDocument && pageCount == nil {
            warning = "Page count unknown"
        } else if slides > 200 {
            warning = "Large file: \(slides) slides"
        } else if kind == "keynote" {
            warning = "Keynote files are converted to PDF first"
        }
        
        return ImportPlan(kind: kind, slides: slides, warning: warning)
    }
}
