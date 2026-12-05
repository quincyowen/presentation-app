import AppKit
import Combine
import Metal
import PresentationCore
import SwiftUI

struct MotionPicker: View {
    @ObservedObject var engine: Engine
    @State private var thumbs: [String: NSImage] = [:]
    @State private var speed = 1.0
    private let renderer = MotionThumbCache()

    var body: some View {
        let itemIndex = engine.plan.slides.indices.contains(engine.liveIndex) ? engine.plan.slides[engine.liveIndex].itemIndex : nil
        let current = MotionResolver.current(catalog: engine.catalog, itemIndex: itemIndex)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Background")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(MotionLibrary.info(current.look).name)
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("Speed")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Slider(value: $speed, in: 0.25...2)
                    .frame(width: 120)
                Button("This item") { engine.setMotion(look: current.look, speed: speed, scope: "item") }
                    .buttonStyle(.plain)
                    .font(.caption.weight(.semibold))
                Button("Service") { engine.setMotion(look: current.look, speed: speed, scope: "service") }
                    .buttonStyle(.plain)
                    .font(.caption.weight(.semibold))
            }
            MotionLookGrid(selected: current.look, thumbs: thumbs) { look in
                engine.setMotion(look: look, speed: speed, scope: "item")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.28))
        .onAppear { speed = current.speed; refresh() }
        .onReceive(Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()) { date in
            refresh(time: date.timeIntervalSinceReferenceDate)
        }
    }

    private func refresh(time: TimeInterval = Date().timeIntervalSinceReferenceDate) {
        let cache = renderer
        DispatchQueue.global(qos: .utility).async {
            var images: [String: NSImage] = [:]
            for look in MotionLibrary.looks {
                if let image = cache.image(for: look.choice(speed: speed), time: time) {
                    images[look.id] = image
                }
            }
            DispatchQueue.main.async { thumbs = images }
        }
    }
}

private final class MotionThumbCache: @unchecked Sendable {
    private let lock = NSLock()
    private var renderer: MotionRenderer?
    private var failed = false

    func image(for choice: MotionChoice, time: TimeInterval) -> NSImage? {
        lock.lock()
        defer { lock.unlock() }
        if renderer == nil, !failed {
            if let device = MTLCreateSystemDefaultDevice() {
                renderer = try? MotionRenderer(device: device)
            }
            failed = renderer == nil
        }
        guard let texture = renderer?.thumbnail(choice: choice, time: time, width: 160, height: 90) else { return nil }
        return MotionThumbCache.image(from: texture)
    }

    private static func image(from texture: MTLTexture) -> NSImage? {
        let width = texture.width
        let height = texture.height
        let row = width * 4
        var bytes = [UInt8](repeating: 0, count: row * height)
        bytes.withUnsafeMutableBytes { raw in
            texture.getBytes(raw.baseAddress!, bytesPerRow: row, from: MTLRegion(origin: MTLOrigin(x: 0, y: 0, z: 0), size: MTLSize(width: width, height: height, depth: 1)), mipmapLevel: 0)
        }
        let data = Data(bytes)
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: row,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                provider: provider,
                decode: nil,
                shouldInterpolate: true,
                intent: .defaultIntent
              ) else { return nil }
        return NSImage(cgImage: image, size: NSSize(width: width, height: height))
    }
}

struct MotionLookGrid: View {
    var selected: String
    var thumbs: [String: NSImage] = [:]
    var choose: (String) -> Void

    var body: some View {
        let looks = MotionLibrary.looks
        VStack(alignment: .leading, spacing: 8) {
            lookRow(Array(looks.prefix(4)))
            lookRow(Array(looks.dropFirst(4)))
        }
    }

    private func lookRow(_ looks: [MotionLookInfo]) -> some View {
        HStack(spacing: 8) {
            ForEach(looks) { look in
                Button { choose(look.id) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Group {
                            if let image = thumbs[look.id] {
                                Image(nsImage: image).resizable().scaledToFill()
                            } else {
                                LinearGradient(
                                    colors: [
                                        Color(red: look.primary.r, green: look.primary.g, blue: look.primary.b),
                                        Color(red: look.secondary.r, green: look.secondary.g, blue: look.secondary.b),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            }
                        }
                        .frame(width: 160, height: 90)
                        .clipped()
                        Text(look.name)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.bottom, 4)
                    }
                    .frame(width: 160)
                    .background(Color.black.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected == look.id ? BoothPalette.amber : Color.white.opacity(0.16), lineWidth: selected == look.id ? 2 : 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(look.name) motion background")
            }
        }
    }
}

extension Engine {
    func setMotion(look: String, speed: Double, scope: String) {
        let info = MotionLibrary.info(MotionLibrary.known(look) ?? MotionLibrary.defaultLook)
        let itemIndex = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemIndex : nil
        let id: String?
        let resolvedScope: String
        if scope == "service" {
            resolvedScope = "service"
            id = nil
        } else if let itemIndex, catalog.order.indices.contains(itemIndex), let songID = catalog.order[itemIndex].songID {
            resolvedScope = "song"
            id = songID
        } else if let itemIndex, catalog.order.indices.contains(itemIndex) {
            resolvedScope = "item"
            id = catalog.order[itemIndex].id
        } else {
            resolvedScope = "service"
            id = nil
        }
        _ = try? apiSetMotion([
            "scope": resolvedScope,
            "id": id ?? "",
            "look": info.id,
            "speed": speed,
            "primary": ["r": info.primary.r, "g": info.primary.g, "b": info.primary.b, "a": info.primary.a],
            "secondary": ["r": info.secondary.r, "g": info.secondary.g, "b": info.secondary.b, "a": info.secondary.a],
        ])
    }
}
