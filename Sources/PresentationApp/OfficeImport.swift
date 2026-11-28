import AppKit
import Foundation
import PDFKit
import PresentationCore

enum OfficeImport {
    static func pptx(url: URL, library: LibraryLayout, includeBackground: Bool) throws -> [PlanSlide] {
        try rejectUnsafeArchive(url)
        let unpacked = FileManager.default.temporaryDirectory.appendingPathComponent("pptx-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: unpacked, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: unpacked) }
        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        unzip.arguments = ["-qq", url.path, "-d", unpacked.path]
        try unzip.run()
        unzip.waitUntilExit()
        guard unzip.terminationStatus == 0 else { throw OfficeImportError.unreadable("That PowerPoint file could not be opened.") }
        let slidesDir = unpacked.appendingPathComponent("ppt/slides")
        let names = ((try? FileManager.default.contentsOfDirectory(at: slidesDir, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.lastPathComponent.hasPrefix("slide") && $0.pathExtension == "xml" }
            .sorted { slideNumber($0) < slideNumber($1) }
        guard !names.isEmpty else { throw OfficeImportError.unreadable("No slides were found in that PowerPoint file.") }
        let images = includeBackground ? mediaImages(in: unpacked) : []
        try library.prepare()
        let itemID = UUID()
        var slides: [PlanSlide] = []
        for (index, slideURL) in names.enumerated() {
            let xml = (try? String(contentsOf: slideURL, encoding: .utf8)) ?? ""
            let lines = SlideText.runs(in: xml)
            var imagePath: String?
            if includeBackground, images.indices.contains(index) || !images.isEmpty {
                let source = images.indices.contains(index) ? images[index] : images[0]
                let dest = library.mediaDirectory.appendingPathComponent("\(itemID.uuidString)-slide-\(index + 1).\(source.pathExtension)")
                try? FileManager.default.copyItem(at: source, to: dest)
                imagePath = dest.path
            }
            slides.append(PlanSlide(
                id: UUID(),
                itemID: itemID,
                itemTitle: url.deletingPathExtension().lastPathComponent,
                itemType: .sermon,
                sectionLabel: "Slide \(index + 1)",
                lines: lines.isEmpty ? ["Slide \(index + 1)"] : lines,
                reference: nil,
                itemIndex: 0,
                imagePath: imagePath
            ))
        }
        return slides
    }

    private static func rejectUnsafeArchive(_ url: URL) throws {
        let list = Process()
        list.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        list.arguments = ["-l", url.path]
        let pipe = Pipe()
        list.standardOutput = pipe
        list.standardError = Pipe()
        try list.run()
        list.waitUntilExit()
        guard list.terminationStatus == 0 else { throw OfficeImportError.unreadable("That PowerPoint file could not be opened.") }
        let listing = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let entries = ZipSafety.entries(fromListing: listing)
        guard !entries.isEmpty else { throw OfficeImportError.unreadable("That PowerPoint file could not be opened.") }
        let total = entries.reduce(0) { $0 + $1.bytes }
        guard total <= ZipSafety.maxUncompressedBytes, entries.allSatisfy({ ZipSafety.isSafeEntry($0.name) }) else {
            throw OfficeImportError.unreadable("That PowerPoint file was rejected.")
        }
    }

    private static func mediaImages(in root: URL) -> [URL] {
        let media = root.appendingPathComponent("ppt/media")
        let allowed = ["png", "jpg", "jpeg", "gif", "tif", "tiff"]
        return ((try? FileManager.default.contentsOfDirectory(at: media, includingPropertiesForKeys: nil)) ?? [])
            .filter { allowed.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func slideNumber(_ url: URL) -> Int {
        Int(url.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "slide", with: "")) ?? 0
    }
}

enum KeynoteImport {
    static var isInstalled: Bool {
        FileManager.default.fileExists(atPath: "/Applications/Keynote.app")
    }

    static func importFile(url: URL, library: LibraryLayout) throws -> [PlanSlide] {
        let ext = url.pathExtension.lowercased()
        if ext == "pdf" { return try PDFSlides.importFile(url: url, library: library) }
        if ext == "pptx" { return try OfficeImport.pptx(url: url, library: library, includeBackground: true) }
        guard ext == "key" else {
            throw OfficeImportError.unreadable("Keynote import takes a .key file, or a PDF or PowerPoint export.")
        }
        guard isInstalled else {
            throw OfficeImportError.unreadable("Keynote is not installed. Export the deck to PDF or PowerPoint and drop that file instead.")
        }
        let pdf = FileManager.default.temporaryDirectory.appendingPathComponent("keynote-\(UUID().uuidString).pdf")
        let script = """
        on run argv
          set inPath to item 1 of argv
          set outPath to item 2 of argv
          tell application id "com.apple.iWork.Keynote"
            open POSIX file inPath
            repeat 40 times
              delay 0.75
              try
                export front document to POSIX file outPath as PDF
                exit repeat
              end try
            end repeat
            close front document saving no
          end tell
        end run
        """
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = ["-e", script, url.path, pdf.path]
        try task.run()
        task.waitUntilExit()
        guard task.terminationStatus == 0, FileManager.default.fileExists(atPath: pdf.path) else {
            throw OfficeImportError.unreadable("Keynote did not export that deck. Export it to PDF or PowerPoint and drop that file.")
        }
        return try PDFSlides.importFile(url: pdf, library: library)
    }
}

enum GoogleSlidesImport {
    static func importDownloadedFile(url: URL, library: LibraryLayout, includeBackground: Bool) throws -> [PlanSlide] {
        switch url.pathExtension.lowercased() {
        case "pdf":
            return try PDFSlides.importFile(url: url, library: library)
        case "pptx":
            return try OfficeImport.pptx(url: url, library: library, includeBackground: includeBackground)
        default:
            throw OfficeImportError.unreadable("Google sign-in comes later. Download the deck as PowerPoint or PDF and drop that file.")
        }
    }
}

enum ServicePDFExport {
    static func export(plan: ServicePlan, to url: URL) throws {
        let document = PDFDocument()
        for (index, slide) in plan.slides.enumerated() {
            let page = PDFPage(image: render(slide)) ?? PDFPage()
            document.insert(page, at: index)
        }
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        guard document.write(to: url) else { throw OfficeImportError.unreadable("The PDF could not be written.") }
    }

    private static func render(_ slide: PlanSlide) -> NSImage {
        let image = NSImage(size: NSSize(width: 1920, height: 1080))
        image.lockFocus()
        NSColor.black.setFill()
        NSRect(x: 0, y: 0, width: 1920, height: 1080).fill()
        if let path = slide.imagePath, let picture = NSImage(contentsOfFile: path) {
            picture.draw(in: NSRect(x: 120, y: 180, width: 1680, height: 780))
        }
        let title = slide.itemTitle as NSString
        title.draw(at: NSPoint(x: 80, y: 980), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 42), .foregroundColor: NSColor.white])
        let body = slide.lines.joined(separator: "\n") as NSString
        body.draw(in: NSRect(x: 120, y: 160, width: 1680, height: 760), withAttributes: [.font: NSFont.systemFont(ofSize: 54), .foregroundColor: NSColor.white])
        image.unlockFocus()
        return image
    }
}

enum OfficeImportError: LocalizedError {
    case unreadable(String)
    var errorDescription: String? {
        switch self {
        case .unreadable(let message): return message
        }
    }
}
