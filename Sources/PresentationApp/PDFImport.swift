import AppKit
import Foundation
import PDFKit
import PresentationCore

enum PDFSlides {
    static func importFile(url: URL, library: LibraryLayout) throws -> [PlanSlide] {
        guard let document = PDFDocument(url: url) else {
            throw PDFImportError.unreadable
        }
        try library.prepare()
        let itemID = UUID()
        var slides: [PlanSlide] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            let image = page.thumbnail(of: NSSize(width: 1920, height: 1080), for: .mediaBox)
            let file = library.mediaDirectory.appendingPathComponent("\(itemID.uuidString)-page-\(index + 1).png")
            guard let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let png = rep.representation(using: .png, properties: [:]) else { continue }
            try AtomicFile.write(png, to: file)
            slides.append(PlanSlide(
                id: UUID(),
                itemID: itemID,
                itemTitle: url.deletingPathExtension().lastPathComponent,
                itemType: .sermon,
                sectionLabel: "Page \(index + 1)",
                lines: ["Page \(index + 1) of \(document.pageCount)"],
                reference: nil,
                itemIndex: 0,
                imagePath: file.path
            ))
        }
        guard !slides.isEmpty else { throw PDFImportError.empty }
        return slides
    }
}

enum PDFImportError: LocalizedError {
    case unreadable
    case empty
    var errorDescription: String? {
        switch self {
        case .unreadable: return "That PDF could not be opened."
        case .empty: return "That PDF has no pages."
        }
    }
}
