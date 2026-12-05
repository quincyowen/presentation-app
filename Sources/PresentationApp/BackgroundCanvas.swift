import AppKit
import CoreGraphics
import Foundation
import IOSurface
import PresentationCore

enum BackgroundCanvas {
    static func draw(surface: IOSurface, top: RGBAColor, bottom: RGBAColor, imagePath: String?, scale: MediaScale = .fill) {
        let width = surface.width
        let height = surface.height
        guard width > 0, height > 0 else { return }
        surface.lock(options: .avoidSync, seed: nil)
        defer { surface.unlock(options: .avoidSync, seed: nil) }
        guard let context = CGContext(
            data: surface.baseAddress,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: surface.bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        let bounds = CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height))
        if let imagePath, !MediaKind.isVideo(imagePath), let image = NSImage(contentsOfFile: imagePath),
           let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            let placed = MediaFit.placement(
                contentWidth: Double(cgImage.width),
                contentHeight: Double(cgImage.height),
                canvasWidth: Double(width),
                canvasHeight: Double(height),
                scale: scale
            )
            context.draw(cgImage, in: CGRect(x: placed.x, y: placed.y, width: placed.width, height: placed.height))
            return
        }
        let steps = 64
        for step in 0..<steps {
            let t = Double(step) / Double(steps - 1)
            let color = GradientFill.mix(top: top, bottom: bottom, t: t)
            context.setFillColor(CGColor(red: color.r, green: color.g, blue: color.b, alpha: color.a))
            let band = bounds.height / CGFloat(steps)
            context.fill(CGRect(x: 0, y: CGFloat(step) * band, width: bounds.width, height: band + 1))
        }
    }
}
