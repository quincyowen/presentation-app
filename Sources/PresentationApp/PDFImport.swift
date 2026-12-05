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
        let images = try PDFPageImages.writePages(of: url, into: library.mediaDirectory)
        var slides: [PlanSlide] = []
        for (index, file) in images.enumerated() {
            let stored = library.mediaDirectory.appendingPathComponent("\(itemID.uuidString)-page-\(index + 1).png")
            if file != stored {
                try? FileManager.default.removeItem(at: stored)
                try FileManager.default.moveItem(at: file, to: stored)
            }
            slides.append(PlanSlide(
                id: UUID(),
                itemID: itemID,
                itemTitle: url.deletingPathExtension().lastPathComponent,
                itemType: .sermon,
                sectionLabel: "Page \(index + 1)",
                lines: ["Page \(index + 1) of \(document.pageCount)"],
                reference: nil,
                itemIndex: 0,
                imagePath: library.mediaDirectory.appendingPathComponent("\(itemID.uuidString)-page-\(index + 1).png").path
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
