import AppKit
import CoreGraphics
import Foundation
import IOSurface
import PresentationCore

enum TextRasterizer {
    static func render(surface: IOSurface, lines: [String], reference: String?, style: ContentStyle, role: RasterRole) {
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
        let font = NSFont(name: style.fontName, size: style.fontSize) ?? NSFont.systemFont(ofSize: style.fontSize, weight: .medium)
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
