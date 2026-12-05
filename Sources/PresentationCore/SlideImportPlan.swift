import Foundation

/// How a dropped deck becomes slides. Keynote itself is not launched, because that asks for permission.
public enum SlideImportPlan: Equatable {
    case pdfPages
    case powerpoint
    case keynoteExportRequired
    case other

    public static func choose(fileExtension: String) -> SlideImportPlan {
        switch fileExtension.lowercased() {
        case "pdf":
            return .pdfPages
        case "pptx", "ppt":
            return .powerpoint
        case "key", "kth":
            return .keynoteExportRequired
        default:
            return .other
        }
    }

    public static let keynoteSkipped = "Keynote is not opened from Presentation, because that asks for permission. Export the deck to PDF or PowerPoint and drop that file."
}

#if canImport(PDFKit)
import CoreGraphics
import ImageIO
import PDFKit
import UniformTypeIdentifiers

public enum PDFPageImages {
    public static func writePages(of url: URL, into directory: URL, width: Int = 1920) throws -> [URL] {
        guard let document = PDFDocument(url: url), document.pageCount > 0 else {
            throw SlideImportError.empty
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var files: [URL] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            let box = page.bounds(for: .mediaBox)
            let scale = box.width > 0 ? CGFloat(width) / box.width : 1
            let pixelsWide = width
            let pixelsHigh = max(1, Int((box.height * scale).rounded()))
            guard let context = CGContext(
                data: nil,
                width: pixelsWide,
                height: pixelsHigh,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { continue }
            context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: pixelsWide, height: pixelsHigh))
            context.scaleBy(x: scale, y: scale)
            page.draw(with: .mediaBox, to: context)
            guard let image = context.makeImage() else { continue }
            let file = directory.appendingPathComponent(String(format: "page-%03d.png", index + 1))
            guard let destination = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil) else { continue }
            CGImageDestinationAddImage(destination, image, nil)
            guard CGImageDestinationFinalize(destination) else { continue }
            files.append(file)
        }
        if files.isEmpty { throw SlideImportError.empty }
        return files
    }
}

public enum SlideImportError: Error, Equatable {
    case empty
}
#endif
