import AppKit

let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
let background = NSBezierPath(roundedRect: NSRect(x: 48, y: 48, width: 928, height: 928), xRadius: 200, yRadius: 200)
NSColor(calibratedRed: 0.07, green: 0.08, blue: 0.11, alpha: 1).setFill()
background.fill()
let letter = "P" as NSString
let attributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 560, weight: .bold),
    .foregroundColor: NSColor(calibratedRed: 0.91, green: 0.66, blue: 0.29, alpha: 1),
]
let letterSize = letter.size(withAttributes: attributes)
letter.draw(
    at: NSPoint(x: (CGFloat(size) - letterSize.width) / 2, y: (CGFloat(size) - letterSize.height) / 2 - 24),
    withAttributes: attributes
)
image.unlockFocus()

guard CommandLine.arguments.count > 1,
      let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    fputs("could not draw the icon\n", stderr)
    exit(1)
}
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
