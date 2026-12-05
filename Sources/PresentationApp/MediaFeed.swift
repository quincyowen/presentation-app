import AppKit
import AVFoundation
import CoreVideo
import Foundation
import IOSurface
import PresentationCore
import QuartzCore

/// Plays a slide video with the audio muted. Frames are copied into the slide surface.
final class MediaFeed {
    private let lock = NSLock()
    private var player: AVPlayer?
    private var output: AVPlayerItemVideoOutput?
    private var endObserver: NSObjectProtocol?
    private(set) var path = ""
    private var scale: MediaScale = .fill
    private var appliedToken = ""
    private var loops = true
    private var trimStartSeconds = 0.0

    func play(path: String) {
        apply(path: path, loop: true, trimStart: 0, trimEnd: 0, position: 0, playing: true, scale: .fill)
    }

    /// Starts, pauses, or seeks a muted clip. Volume stays at zero.
    func apply(path: String, loop: Bool, trimStart: Double, trimEnd: Double, position: Double, playing: Bool, scale: MediaScale) {
        self.scale = scale
        let token = "\(path)|\(loop)|\(trimStart)|\(trimEnd)|\(playing)|\(String(format: "%.3f", position))|\(scale.rawValue)"
        guard token != appliedToken else { return }
        appliedToken = token
        self.path = path
        loops = loop
        trimStartSeconds = max(0, trimStart)
        let url = URL(fileURLWithPath: path)
        DispatchQueue.main.async { [weak self] in
            guard let self, self.path == path else { return }
            if self.player?.currentItem == nil || self.player?.currentItem?.asset as? AVURLAsset == nil {
                self.openPlayer(url: url)
            } else if let asset = self.player?.currentItem?.asset as? AVURLAsset, asset.url.path != url.path {
                self.openPlayer(url: url)
            }
            guard let player = self.player, let item = player.currentItem else { return }
            let start = CMTime(seconds: max(0, trimStart), preferredTimescale: 600)
            if trimEnd > trimStart {
                item.forwardPlaybackEndTime = CMTime(seconds: trimEnd, preferredTimescale: 600)
            } else {
                item.forwardPlaybackEndTime = .invalid
            }
            let target = CMTime(seconds: max(trimStart, position), preferredTimescale: 600)
            player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
            player.isMuted = true
            player.volume = 0
            if playing {
                player.play()
            } else {
                player.pause()
                if position <= 0 {
                    player.seek(to: start, toleranceBefore: .zero, toleranceAfter: .zero)
                }
            }
        }
    }

    private func openPlayer(url: URL) {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        let item = AVPlayerItem(url: url)
        let output = AVPlayerItemVideoOutput(pixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
        ])
        item.add(output)
        let player = AVPlayer(playerItem: item)
        player.isMuted = true
        player.volume = 0
        player.actionAtItemEnd = .none
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self, weak player] _ in
            guard let self, let player else { return }
            let start = CMTime(seconds: self.trimStartSeconds, preferredTimescale: 600)
            player.seek(to: start, toleranceBefore: .zero, toleranceAfter: .zero)
            if self.loops {
                player.play()
            } else {
                player.pause()
            }
        }
        lock.lock()
        self.output = output
        self.player = player
        lock.unlock()
    }

    func stop() {
        path = ""
        appliedToken = ""
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.lock.lock()
            let player = self.player
            let endObserver = self.endObserver
            self.player = nil
            self.output = nil
            self.endObserver = nil
            self.lock.unlock()
            player?.pause()
            if let endObserver {
                NotificationCenter.default.removeObserver(endObserver)
            }
        }
    }

    func blit(into surface: IOSurface) -> Bool {
        lock.lock()
        let output = self.output
        lock.unlock()
        guard let output else { return false }
        let time = output.itemTime(forHostTime: CACurrentMediaTime())
        guard output.hasNewPixelBuffer(forItemTime: time),
              let buffer = output.copyPixelBuffer(forItemTime: time, itemTimeForDisplay: nil) else { return false }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let source = CVPixelBufferGetBaseAddress(buffer) else { return false }
        let sourceRow = CVPixelBufferGetBytesPerRow(buffer)
        let sourceWidth = CVPixelBufferGetWidth(buffer)
        let sourceHeight = CVPixelBufferGetHeight(buffer)
        guard sourceWidth > 0, sourceHeight > 0 else { return false }
        surface.lock(options: [], seed: nil)
        defer { surface.unlock(options: [], seed: nil) }
        let destination = surface.baseAddress
        let destinationRow = surface.bytesPerRow
        let destinationWidth = surface.width
        let destinationHeight = surface.height
        guard destinationWidth > 0, destinationHeight > 0 else { return false }
        let placed = MediaFit.placement(
            contentWidth: Double(sourceWidth),
            contentHeight: Double(sourceHeight),
            canvasWidth: Double(destinationWidth),
            canvasHeight: Double(destinationHeight),
            scale: scale
        )
        for y in 0..<destinationHeight {
            let destinationLine = destination.advanced(by: y * destinationRow).assumingMemoryBound(to: UInt8.self)
            let sampleY = (Double(y) + 0.5 - placed.y) / placed.height
            for x in 0..<destinationWidth {
                let offset = x * 4
                let sampleX = (Double(x) + 0.5 - placed.x) / placed.width
                guard placed.width > 0, placed.height > 0, sampleX >= 0, sampleY >= 0, sampleX < 1, sampleY < 1 else {
                    destinationLine[offset] = 0
                    destinationLine[offset + 1] = 0
                    destinationLine[offset + 2] = 0
                    destinationLine[offset + 3] = 255
                    continue
                }
                let sourceX = min(sourceWidth - 1, max(0, Int(sampleX * Double(sourceWidth)))) * 4
                let sourceY = min(sourceHeight - 1, max(0, Int(sampleY * Double(sourceHeight))))
                let sourceLine = source.advanced(by: sourceY * sourceRow).assumingMemoryBound(to: UInt8.self)
                destinationLine[offset] = sourceLine[sourceX]
                destinationLine[offset + 1] = sourceLine[sourceX + 1]
                destinationLine[offset + 2] = sourceLine[sourceX + 2]
                destinationLine[offset + 3] = sourceLine[sourceX + 3]
            }
        }
        return true
    }
}

enum DemoMedia {
    static func write(into directory: URL) throws -> (image: URL, video: URL) {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let image = directory.appendingPathComponent("service-still.png")
        let video = directory.appendingPathComponent("service-clip.mp4")
        try writeStill(to: image)
        try writeClip(to: video)
        return (image, video)
    }

    private static func writeStill(to url: URL) throws {
        let image = NSImage(size: NSSize(width: 1920, height: 1080))
        image.lockFocus()
        NSColor(calibratedRed: 0.08, green: 0.22, blue: 0.38, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: 1920, height: 1080)).fill()
        let text = "Still image" as NSString
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 96, weight: .semibold),
            .foregroundColor: NSColor.white,
            .paragraphStyle: style,
        ]
        text.draw(in: NSRect(x: 160, y: 460, width: 1600, height: 160), withAttributes: attributes)
        image.unlockFocus()
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try png.write(to: url, options: .atomic)
    }

    private static func writeClip(to url: URL) throws {
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: 1280,
            AVVideoHeightKey: 720,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
            kCVPixelBufferWidthKey as String: 1280,
            kCVPixelBufferHeightKey as String: 720,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: .zero)
        let frames = 60
        for frame in 0..<frames {
            while !input.isReadyForMoreMediaData {
                Thread.sleep(forTimeInterval: 0.005)
            }
            var buffer: CVPixelBuffer?
            CVPixelBufferCreate(kCFAllocatorDefault, 1280, 720, kCVPixelFormatType_32BGRA, nil, &buffer)
            guard let buffer else { continue }
            CVPixelBufferLockBaseAddress(buffer, [])
            if let base = CVPixelBufferGetBaseAddress(buffer) {
                let row = CVPixelBufferGetBytesPerRow(buffer)
                let shade = UInt8(40 + (frame % 30) * 6)
                for y in 0..<720 {
                    let line = base.advanced(by: y * row).assumingMemoryBound(to: UInt8.self)
                    for x in 0..<1280 {
                        let offset = x * 4
                        line[offset] = shade
                        line[offset + 1] = UInt8(80 + frame)
                        line[offset + 2] = 180
                        line[offset + 3] = 255
                    }
                }
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            let time = CMTime(value: CMTimeValue(frame), timescale: 30)
            if !adaptor.append(buffer, withPresentationTime: time) { break }
        }
        input.markAsFinished()
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
        if writer.status != .completed { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }
}
