import AppKit
import CoreGraphics
import Foundation
import IOSurface
import PresentationCore

enum BackgroundCanvas {
    static func draw(surface: IOSurface, top: RGBAColor, bottom: RGBAColor, imagePath: String?) {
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
            let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
            let scale = max(bounds.width / imageSize.width, bounds.height / imageSize.height)
            let fitted = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
            let origin = CGPoint(x: (bounds.width - fitted.width) / 2, y: (bounds.height - fitted.height) / 2)
            context.draw(cgImage, in: CGRect(origin: origin, size: fitted))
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
