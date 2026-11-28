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
    struct AppLocation: Equatable {
        var bundleID: String
        var url: URL
        var version: String
    }

    /// The newest Keynote on disk. Keynote 14.5 at `/Applications/Keynote.app`
    /// (`com.apple.iWork.Keynote`) shows "use the new version" whenever it launches
    /// if Keynote 16 is also installed, so that older copy is not used.
    static func currentApp() -> AppLocation? {
        let candidates = [
            URL(fileURLWithPath: "/Applications/Keynote.app"),
            URL(fileURLWithPath: "/Applications/Keynote Creator Studio.app"),
        ]
        let found: [AppLocation] = candidates.compactMap { url in
            guard let dict = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist")),
                  let bundleID = dict["CFBundleIdentifier"] as? String,
                  let version = dict["CFBundleShortVersionString"] as? String else { return nil }
            return AppLocation(bundleID: bundleID, url: url, version: version)
        }
        return found.max { version($0.version, precedes: $1.version) }
    }

    static var isInstalled: Bool { currentApp() != nil }

    static func importFile(url: URL, library: LibraryLayout) throws -> [PlanSlide] {
        let ext = url.pathExtension.lowercased()
        if ext == "pdf" { return try PDFSlides.importFile(url: url, library: library) }
        if ext == "pptx" { return try OfficeImport.pptx(url: url, library: library, includeBackground: true) }
        guard ext == "key" else {
            throw OfficeImportError.unreadable("Keynote import takes a .key file, or a PDF or PowerPoint export.")
        }
        guard let keynote = currentApp() else {
            throw OfficeImportError.unreadable("Keynote is not installed. Export the deck to PDF or PowerPoint and drop that file instead.")
        }
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("keynote-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: work) }
        let copy = work.appendingPathComponent(url.lastPathComponent)
        try FileManager.default.copyItem(at: url, to: copy)
        stripQuarantine(copy)
        let pdf = work.appendingPathComponent(url.deletingPathExtension().lastPathComponent + ".pdf")
        try exportPDF(keynote: keynote, source: copy, destination: pdf)
        return try PDFSlides.importFile(url: pdf, library: library)
    }

    /// Opens `source` by POSIX path and exports a PDF. The file object is built outside Keynote so `open` does not show a file dialog.
    static func exportPDF(keynote: AppLocation, source: URL, destination: URL, timeout: TimeInterval = 40) throws {
        let script = """
        on run argv
          set inFile to POSIX file (item 1 of argv) as alias
          set outFile to POSIX file (item 2 of argv)
          tell application id "\(keynote.bundleID)"
            set theDoc to open inFile
            with timeout of 25 seconds
              export theDoc to outFile as PDF with properties {export style:IndividualSlides, PDF image quality:Better}
            end timeout
            close theDoc saving no
          end tell
          return "exported"
        end run
        """
        let result = try runAppleScript(script, arguments: [source.path, destination.path], timeout: timeout)
        guard result.terminationStatus == 0, FileManager.default.fileExists(atPath: destination.path) else {
            throw OfficeImportError.unreadable(failureMessage(result.standardError, status: result.terminationStatus))
        }
    }

    private static func failureMessage(_ standardError: String, status: Int32) -> String {
        let text = standardError.trimmingCharacters(in: .whitespacesAndNewlines)
        if status == 15 || text.localizedCaseInsensitiveContains("timed out") {
            return "Keynote did not finish exporting within the time limit. If macOS is asking to control Keynote, choose Allow and try again. If Keynote is showing a first-launch window, finish that setup and try again."
        }
        if text.contains("-1743") || text.localizedCaseInsensitiveContains("not authorized") || text.localizedCaseInsensitiveContains("not permitted") {
            return "macOS has not allowed Automation control of Keynote. Allow it in System Settings → Privacy & Security → Automation, then import again."
        }
        if text.isEmpty {
            return "Keynote could not export that deck."
        }
        return "Keynote could not export that deck. \(text)"
    }

    private static func stripQuarantine(_ url: URL) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        task.arguments = ["-d", "com.apple.quarantine", url.path]
        task.standardOutput = Pipe()
        task.standardError = Pipe()
        try? task.run()
        task.waitUntilExit()
    }

    private static func runAppleScript(_ source: String, arguments: [String], timeout: TimeInterval) throws -> (terminationStatus: Int32, standardError: String) {
        let scriptURL = FileManager.default.temporaryDirectory.appendingPathComponent("keynote-\(UUID().uuidString).applescript")
        try source.write(to: scriptURL, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: scriptURL) }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = [scriptURL.path] + arguments
        let output = Pipe()
        let errors = Pipe()
        task.standardOutput = output
        task.standardError = errors
        try task.run()
        let deadline = Date().addingTimeInterval(timeout)
        while task.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.2)
        }
        if task.isRunning {
            task.terminate()
            let grace = Date().addingTimeInterval(2)
            while task.isRunning && Date() < grace {
                Thread.sleep(forTimeInterval: 0.1)
            }
            if task.isRunning { task.interrupt() }
            return (15, "timed out")
        }
        let errorText = String(data: errors.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (task.terminationStatus, errorText)
    }

    private static func version(_ lhs: String, precedes rhs: String) -> Bool {
        let left = lhs.split(separator: ".").map { Int($0) ?? 0 }
        let right = rhs.split(separator: ".").map { Int($0) ?? 0 }
        let count = max(left.count, right.count)
        for index in 0..<count {
            let a = index < left.count ? left[index] : 0
            let b = index < right.count ? right[index] : 0
            if a != b { return a < b }
        }
        return false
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
