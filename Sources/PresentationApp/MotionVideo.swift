import AVFoundation
import CoreVideo
import Foundation
import IOSurface
import QuartzCore

/// Seamless looping background video. The player is muted before it starts, and the volume stays at zero.
final class MotionVideo {
    static let staysMuted = true
    private var path = ""
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var output: AVPlayerItemVideoOutput?

    func copyFrame(path: String, into surface: IOSurface) -> Bool {
        if path != self.path { attach(path: path) }
        guard let output else { return false }
        let time = output.itemTime(forHostTime: CACurrentMediaTime())
        guard output.hasNewPixelBuffer(forItemTime: time),
              let buffer = output.copyPixelBuffer(forItemTime: time, itemTimeForDisplay: nil) else { return false }
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let source = CVPixelBufferGetBaseAddress(buffer) else { return false }
        surface.lock(options: [], seed: nil)
        defer { surface.unlock(options: [], seed: nil) }
        let height = min(surface.height, CVPixelBufferGetHeight(buffer))
        let width = min(surface.width, CVPixelBufferGetWidth(buffer))
        let row = min(surface.bytesPerRow, CVPixelBufferGetBytesPerRow(buffer))
        let bytes = row * height
        if bytes > 0, width > 0 {
            surface.baseAddress.copyMemory(from: source, byteCount: min(bytes, surface.bytesPerRow * surface.height))
        }
        return true
    }

    func stop() {
        player?.pause()
        player = nil
        looper = nil
        output = nil
        path = ""
    }

    private func attach(path: String) {
        stop()
        self.path = path
        let asset = AVAsset(url: URL(fileURLWithPath: path))
        let item = AVPlayerItem(asset: asset)
        let output = AVPlayerItemVideoOutput(pixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
        ])
        item.add(output)
        let player = AVQueuePlayer()
        player.isMuted = true
        player.volume = 0
        let looper = AVPlayerLooper(player: player, templateItem: item)
        self.player = player
        self.looper = looper
        self.output = output
        player.play()
    }
}
