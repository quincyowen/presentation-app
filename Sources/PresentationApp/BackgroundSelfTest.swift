import AppKit
import AVFoundation
import CoreVideo
import Foundation
import IOSurface
import ImageIO
import PresentationCore
import UniformTypeIdentifiers

/// `--background-selftest <dir>`: renders every kind of background through the real compositor into an offscreen
/// virtual output and reads the pixels back. Nothing opens a window, plays audio, or touches NDI, cameras or the
/// saved catalog. Exit status is the number of failed checks.
enum BackgroundSelfTest {
    static func directory() -> URL? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "--background-selftest") else { return nil }
        let path = args.indices.contains(index + 1) ? args[index + 1] : NSTemporaryDirectory() + "background-selftest"
        return URL(fileURLWithPath: path)
    }

    static func start(directory: URL) {
        let thread = Thread {
            let failures = run(directory: directory)
            exit(Int32(min(failures, 100)))
        }
        thread.name = "background-selftest"
        thread.start()
    }

    private struct Pixel { var r: Int; var g: Int; var b: Int; var a: Int }

    private static var failures = 0
    private static var lines: [String] = []

    private static func check(_ name: String, _ ok: Bool, _ detail: String = "") {
        lines.append("\(ok ? "PASS" : "FAIL") \(name)\(detail.isEmpty ? "" : " — \(detail)")")
        if !ok { failures += 1 }
    }

    static func run(directory: URL) -> Int {
        failures = 0
        lines = []
        let fm = FileManager.default
        try? fm.removeItem(at: directory)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            let report = lines.joined(separator: "\n") + "\n\(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")\n"
            try? report.write(to: directory.appendingPathComponent("report.txt"), atomically: true, encoding: .utf8)
            FileHandle.standardOutput.write(Data(report.utf8))
        }
        guard let compositor = try? Compositor() else {
            check("compositor starts", false, "no Metal device")
            return failures
        }
        let feed = MediaFeed()
        compositor.attachMedia(feed)
        compositor.start()
        defer { compositor.stop() }

        let output = RenderOutput(
            id: UUID(), name: "Selftest", kind: .virtualOutput, width: 1920, height: 1080, fps: 30,
            includeAlpha: false, alphaMode: .straight, layers: LayerKind.stackOrder, enabled: true, timingMark: false, sender: nil
        )
        let catalog = (try? SongCatalogStore.loadOrSeed(at: directory.appendingPathComponent("catalog.json"))) ?? SongCatalog.empty()
        var cleared = Set<LayerKind>()
        var lines_: [String] = []

        func show(_ live: LiveBackground, slide: [String]) {
            var snapshot = RenderSnapshot()
            snapshot.outputs = [output]
            snapshot.screen = live.top
            snapshot.background = live.bottom
            snapshot.backgroundCleared = cleared.contains(.background)
            snapshot.screenCleared = cleared.contains(.background)
            snapshot.backgroundMediaPath = live.mediaPath
            snapshot.backgroundStill = live.mediaPath.map { !MediaKind.isVideo($0) } ?? false
            snapshot.slideLines = slide
            snapshot.slideCleared = slide.isEmpty
            snapshot.liveCleared = true
            compositor.setSnapshot(snapshot)
        }
        _ = lines_
        lines_ = []

        func sample(_ x: Double, _ y: Double) -> Pixel? {
            guard let surface = compositor.previewSurface(id: output.id) else { return nil }
            surface.lock(options: .readOnly, seed: nil)
            defer { surface.unlock(options: .readOnly, seed: nil) }
            let px = min(surface.width - 1, max(0, Int(x * Double(surface.width))))
            let py = min(surface.height - 1, max(0, Int(y * Double(surface.height))))
            let base = surface.baseAddress.assumingMemoryBound(to: UInt8.self)
            let i = py * surface.bytesPerRow + px * 4
            return Pixel(r: Int(base[i + 2]), g: Int(base[i + 1]), b: Int(base[i]), a: Int(base[i + 3]))
        }

        func settle(_ seconds: Double = 0.6) { Thread.sleep(forTimeInterval: seconds) }

        func near(_ p: Pixel?, _ r: Double, _ g: Double, _ b: Double, tolerance: Int = 10) -> Bool {
            guard let p else { return false }
            return abs(p.r - Int((r * 255).rounded())) <= tolerance
                && abs(p.g - Int((g * 255).rounded())) <= tolerance
                && abs(p.b - Int((b * 255).rounded())) <= tolerance
        }

        func describe(_ p: Pixel?) -> String {
            p.map { "rgb(\($0.r),\($0.g),\($0.b),a\($0.a))" } ?? "no frame"
        }

        // Colors: the rendered top-left pixel must be closest to the live tile's own top color, not another tile's.
        let colors = BackgroundResolver.colors(in: catalog)
        func distance(_ p: Pixel, _ c: RGBAColor) -> Double {
            let dr = Double(p.r) - c.r * 255, dg = Double(p.g) - c.g * 255, db = Double(p.b) - c.b * 255
            return (dr * dr + dg * dg + db * db).squareRoot()
        }
        for color in colors {
            let live = LiveBackground(source: .color(id: color.id), top: color.top, bottom: color.bottom)
            show(live, slide: [])
            settle()
            guard let top = sample(0.03, 0.02), let bottom = sample(0.03, 0.9) else {
                check("color \(color.name) renders", false, "no frame")
                continue
            }
            let nearest = colors.min { distance(top, $0.top) < distance(top, $1.top) }
            check("color \(color.name) renders its own top color", nearest?.id == color.id && distance(top, color.top) < 45, describe(top))
            check("color \(color.name) bottom is darker than top (or equal for Black)", bottom.r + bottom.g + bottom.b <= top.r + top.g + top.b + 40, describe(bottom))
        }

        // Media files in every supported format.
        let media = directory.appendingPathComponent("media")
        try? fm.createDirectory(at: media, withIntermediateDirectories: true)
        var stills: [(String, URL)] = []
        for (name, type) in [("png", UTType.png), ("jpg", UTType.jpeg), ("heic", UTType.heic)] {
            let url = media.appendingPathComponent("split.\(name)")
            if writeSplitImage(to: url, type: type) { stills.append((name, url)) } else { check("write \(name) test file", false, "encoder unavailable") }
        }
        var videos: [(String, URL)] = []
        if let demo = try? DemoMedia.write(into: media) {
            videos.append(("mp4", demo.video))
            for (ext, type) in [("mov", AVFileType.mov), ("m4v", AVFileType.m4v)] {
                let url = media.appendingPathComponent("clip.\(ext)")
                if transcode(demo.video, to: url, type: type) { videos.append((ext, url)) } else { check("write \(ext) test file", false, "export failed") }
            }
        } else {
            check("write demo clip", false, "AVAssetWriter failed")
        }

        for (name, url) in stills {
            let live = LiveBackground(source: .media(path: url.path, isVideo: false), top: .black, bottom: .black)
            show(live, slide: [])
            settle()
            let left = sample(0.1, 0.5)
            let right = sample(0.9, 0.5)
            check("image .\(name) left half is red", near(left, 1, 0, 0, tolerance: 60), describe(left))
            check("image .\(name) right half is blue", near(right, 0, 0, 1, tolerance: 60), describe(right))
            show(live, slide: ["Line one", "Line two"])
            settle(0.4)
            check("image .\(name) stays after switching slides", near(sample(0.05, 0.5), 1, 0, 0, tolerance: 60), describe(sample(0.05, 0.5)))
        }

        for (name, url) in videos {
            let live = LiveBackground(source: .media(path: url.path, isVideo: true), top: .black, bottom: .black)
            show(live, slide: [])
            settle(1.0)
            var seen = Set<String>()
            var bright = 0
            for _ in 0..<14 {
                if let p = sample(0.5, 0.5) {
                    seen.insert("\(p.r / 4),\(p.g / 4),\(p.b / 4)")
                    if p.g > 60 { bright += 1 }
                }
                settle(0.35)
            }
            check("video .\(name) shows frames", bright > 0, "non-black samples \(bright)")
            check("video .\(name) plays (frames change over ~5 s)", seen.count >= 3, "\(seen.count) distinct frames")
            check("video .\(name) loops (still showing after 5 s on a 2 s clip)", bright >= 13, "non-black samples \(bright) of 14")
            show(live, slide: ["Words over video"])
            settle(0.5)
            check("video .\(name) stays after switching slides", (sample(0.03, 0.03)?.g ?? 0) > 60, describe(sample(0.03, 0.03)))
        }

        // Clear Background, then bring things back, including a color that was live before a video.
        if let color = colors.first(where: { $0.id != "black" }) ?? colors.first {
            let live = LiveBackground(source: .color(id: color.id), top: color.top, bottom: color.bottom)
            show(live, slide: [])
            settle()
            if let video = videos.first {
                show(LiveBackground(source: .media(path: video.1.path, isVideo: true), top: color.top, bottom: color.bottom), slide: [])
                settle(1.0)
                show(live, slide: [])
                settle()
                let p = sample(0.03, 0.02)
                check("color \(color.name) replaces a video that was live", (p.map { distance($0, color.top) < 45 } ?? false), describe(p))
                show(LiveBackground(source: .media(path: video.1.path, isVideo: true), top: color.top, bottom: color.bottom), slide: [])
                settle(1.0)
                cleared.insert(.background)
                show(LiveBackground(source: .none, top: color.top, bottom: color.bottom), slide: [])
                settle()
                let c = sample(0.5, 0.5)
                check("Clear Background after video shows no video", (c?.a ?? 255) == 0 || ((c?.r ?? 255) < 12 && (c?.g ?? 255) < 12 && (c?.b ?? 255) < 12), describe(c))
                cleared.remove(.background)
                show(live, slide: [])
                settle()
                let back = sample(0.03, 0.02)
                check("color \(color.name) returns after Clear Background", (back.map { distance($0, color.top) < 45 } ?? false), describe(back))
            }
            if let still = stills.first {
                show(LiveBackground(source: .media(path: still.1.path, isVideo: false), top: color.top, bottom: color.bottom), slide: [])
                settle()
                cleared.insert(.background)
                show(LiveBackground(source: .none, top: color.top, bottom: color.bottom), slide: [])
                settle()
                let c = sample(0.1, 0.5)
                check("Clear Background after image shows no image", (c?.a ?? 255) == 0 || ((c?.r ?? 255) < 12 && (c?.g ?? 255) < 12 && (c?.b ?? 255) < 12), describe(c))
                cleared.remove(.background)
            }
        }
        return failures
    }

    private static func writeSplitImage(to url: URL, type: UTType) -> Bool {
        let width = 640, height = 360
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return false }
        context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
        context.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        context.fill(CGRect(x: width / 2, y: 0, width: width / 2, height: height))
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination)
    }

    private static func transcode(_ source: URL, to url: URL, type: AVFileType) -> Bool {
        try? FileManager.default.removeItem(at: url)
        guard let session = AVAssetExportSession(asset: AVURLAsset(url: source), presetName: AVAssetExportPresetPassthrough) else { return false }
        session.outputURL = url
        session.outputFileType = type
        let done = DispatchSemaphore(value: 0)
        session.exportAsynchronously { done.signal() }
        done.wait()
        return session.status == .completed
    }
}
