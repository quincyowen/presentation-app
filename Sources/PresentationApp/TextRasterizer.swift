import AppKit
import CoreGraphics
import Foundation
import IOSurface
import PresentationCore

enum TextRasterizer {
    static func render(surface: IOSurface, lines: [String], reference: String?, style: ContentStyle, role: RasterRole, imagePath: String? = nil, imageX: Double? = nil, imageY: Double? = nil, imageScale: Double? = nil, imageOpacity: Double = 1) {
        let width = surface.width
        let height = surface.height
        guard width > 0, height > 0 else { return }
        surface.lock(options: .avoidSync, seed: nil)
        defer { surface.unlock(options: .avoidSync, seed: nil) }
        let base = surface.baseAddress
        let bytesPerRow = surface.bytesPerRow
        memset(base, 0, bytesPerRow * height)
        guard let context = CGContext(
            data: base,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        if role == .slide, let imagePath, let image = NSImage(contentsOfFile: imagePath) {
            drawImage(image, in: context, bounds: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
            return
        }
        let capped = Array(lines.prefix(max(1, style.lineCap)))
        switch role {
        case .slide:
            drawBlock(capped, reference: reference, style: style, in: context, rect: CGRect(x: 80, y: CGFloat(height) * 0.22, width: CGFloat(width) - 160, height: CGFloat(height) * 0.56), referenceAtBottom: true)
        case .lowerThird:
            let barHeight = CGFloat(height) * 0.24
            let bar = CGRect(x: 0, y: CGFloat(height) - barHeight, width: CGFloat(width), height: barHeight)
            context.setFillColor(cg(style.barColor))
            context.fill(bar)
            context.setFillColor(cg(style.accentColor))
            context.fill(CGRect(x: 0, y: bar.minY, width: CGFloat(width), height: 6))
            drawBlock(capped, reference: reference, style: style, in: context, rect: bar.insetBy(dx: 48, dy: 18), referenceAtBottom: false)
        case .announcement:
            let card = CGRect(x: CGFloat(width) * 0.12, y: CGFloat(height) * 0.3, width: CGFloat(width) * 0.76, height: CGFloat(height) * 0.4)
            context.setFillColor(cg(style.barColor))
            context.fill(card)
            drawBlock(capped, reference: nil, style: style, in: context, rect: card.insetBy(dx: 36, dy: 24), referenceAtBottom: false)
        case .overlay:
            if let imagePath, let image = NSImage(contentsOfFile: imagePath) {
                let box: CGRect
                if let imageScale {
                    let widthF = CGFloat(width)
                    let heightF = CGFloat(height)
                    box = CGRect(x: widthF * CGFloat(imageX ?? 0), y: heightF * CGFloat(imageY ?? 0), width: widthF * CGFloat(imageScale), height: heightF * CGFloat(imageScale))
                } else {
                    box = CGRect(x: CGFloat(width) * 0.3, y: CGFloat(height) * 0.25, width: CGFloat(width) * 0.4, height: CGFloat(height) * 0.5)
                }
                drawFitted(image, in: context, bounds: box, opacity: CGFloat(imageOpacity), matte: imageScale == nil)
                return
            }
            let chip = CGRect(x: CGFloat(width) - 360, y: 36, width: 320, height: 84)
            context.setFillColor(cg(style.barColor))
            context.fill(chip)
            drawBlock(capped, reference: nil, style: style, in: context, rect: chip.insetBy(dx: 16, dy: 12), referenceAtBottom: false)
        case .message:
            let banner = CGRect(x: 80, y: 48, width: CGFloat(width) - 160, height: 110)
            context.setFillColor(cg(style.barColor))
            context.fill(banner)
            drawBlock(capped, reference: nil, style: style, in: context, rect: banner.insetBy(dx: 24, dy: 16), referenceAtBottom: false)
        }
    }

    private static func drawBlock(_ lines: [String], reference: String?, style: ContentStyle, in context: CGContext, rect: CGRect, referenceAtBottom: Bool) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byWordWrapping
        let fitted = fittedSize(lines: lines, style: style, width: rect.width, height: max(40, rect.height - 40))
        let font = NSFont(name: style.fontName, size: fitted) ?? NSFont.systemFont(ofSize: fitted, weight: .medium)
        let text = lines.joined(separator: "\n")
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: ns(style.textColor),
            .paragraphStyle: paragraph,
        ]
        let referenceFont = NSFont(name: style.fontName, size: max(18, style.fontSize * 0.42)) ?? font
        let referenceAttributes: [NSAttributedString.Key: Any] = [
            .font: referenceFont,
            .foregroundColor: ns(style.accentColor),
            .paragraphStyle: paragraph,
        ]
        var textRect = rect
        if let reference, !reference.isEmpty {
            let refRect: CGRect
            if referenceAtBottom {
                refRect = CGRect(x: rect.minX, y: rect.maxY - 36, width: rect.width, height: 36)
                textRect.size.height -= 40
            } else {
                refRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 32)
                textRect.origin.y += 34
                textRect.size.height -= 34
            }
            NSAttributedString(string: reference, attributes: referenceAttributes).draw(with: refRect, options: [.usesLineFragmentOrigin])
        }
        NSAttributedString(string: text, attributes: attributes).draw(with: textRect, options: [.usesLineFragmentOrigin])
    }

    /// Shrinks toward a floor so a long line still fits, and stops before the text becomes unreadably small.
    private static func fittedSize(lines: [String], style: ContentStyle, width: CGFloat, height: CGFloat) -> CGFloat {
        let floor = max(28, style.fontSize * 0.62)
        var size = style.fontSize
        let text = lines.joined(separator: "\n")
        while size > floor {
            let font = NSFont(name: style.fontName, size: size) ?? NSFont.systemFont(ofSize: size)
            let bounds = (text as NSString).boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: font]
            )
            if bounds.height <= height { return size }
            size -= 2
        }
        return floor
    }

    private static func drawFitted(_ image: NSImage, in context: CGContext, bounds: CGRect, opacity: CGFloat, matte: Bool) {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return }
        let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
        guard imageSize.width > 0, imageSize.height > 0, bounds.width > 0, bounds.height > 0 else { return }
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let fitted = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let origin = CGPoint(x: bounds.minX + (bounds.width - fitted.width) / 2, y: bounds.minY + (bounds.height - fitted.height) / 2)
        context.saveGState()
        context.setAlpha(max(0, min(1, opacity)))
        if matte {
            context.setFillColor(CGColor(gray: 0, alpha: 1))
            context.fill(bounds)
        }
        context.draw(cgImage, in: CGRect(origin: origin, size: fitted))
        context.restoreGState()
    }

    private static func drawImage(_ image: NSImage, in context: CGContext, bounds: CGRect) {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return }
        let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let fitted = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let origin = CGPoint(x: (bounds.width - fitted.width) / 2, y: (bounds.height - fitted.height) / 2)
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(bounds)
        context.draw(cgImage, in: CGRect(origin: origin, size: fitted))
    }

    private static func cg(_ color: RGBAColor) -> CGColor {
        CGColor(red: color.r, green: color.g, blue: color.b, alpha: color.a)
    }

    private static func ns(_ color: RGBAColor) -> NSColor {
        NSColor(srgbRed: color.r, green: color.g, blue: color.b, alpha: color.a)
    }
}

enum RasterRole {
    case slide
    case lowerThird
    case announcement
    case overlay
    case message
}
