import AppKit
import IOSurface
import PresentationCore
import SwiftUI

struct AudienceModel: Equatable {
    var lines: [String]
    var reference: String
    var top: RGBAColor
    var bottom: RGBAColor
    var clearWords: Bool
    var clearBackground: Bool
    var logo: Bool
    var logoText: String
    var logoImagePath: String? = nil
    var backgroundImagePath: String? = nil
    var logoX: Double = 0.29
    var logoY: Double = 0.25
    var logoScale: Double = 0.42
    var logoOpacity: Double = 1
    var logoFade: Double = 0.35
    var backgroundScale: String = "fill"
    var usesLiveMotion: Bool = false
    var blackout: Bool
    var placeholder: String

    static let empty = AudienceModel(
        lines: [],
        reference: "",
        top: .black,
        bottom: .black,
        clearWords: false,
        clearBackground: false,
        logo: false,
        logoText: "",
        blackout: false,
        placeholder: ""
    )
}

struct MotionPlate: NSViewRepresentable {
    var surface: IOSurface

    func makeNSView(context: Context) -> MotionPlateView {
        let view = MotionPlateView()
        view.surface = surface
        return view
    }

    func updateNSView(_ view: MotionPlateView, context: Context) {
        view.surface = surface
    }
}

final class MotionPlateView: NSView {
    var surface: IOSurface? {
        didSet { layer?.contents = surface }
    }
    private var timer: Timer?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.contentsGravity = .resizeAspectFill
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer?.invalidate()
        guard window != nil else { return }
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.layer?.contents = self?.surface
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}

extension RGBAColor {
    var color: Color { Color(red: r, green: g, blue: b, opacity: a) }
}

struct AudienceFrame: View {
    var model: AudienceModel
    var surface: IOSurface? = nil

    var body: some View {
        GeometryReader { geo in
            let lyricSize = max(18, min(geo.size.width, geo.size.height) * 0.072)
            ZStack {
                backdrop
                if model.blackout {
                    Color.black
                } else if model.clearWords && !model.logo {
                    Color.clear
                } else if model.lines.isEmpty && !model.logo {
                    Text(model.placeholder.isEmpty ? "" : model.placeholder)
                        .font(.system(size: lyricSize * 0.55, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                } else if !model.logo || (!model.lines.isEmpty && model.logoScale < 0.3) {
                    VStack(spacing: lyricSize * 0.28) {
                        Text(model.lines.joined(separator: "\n"))
                            .font(.system(size: lyricSize, weight: .semibold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.55), radius: 10, y: 2)
                            .minimumScaleFactor(0.45)
                            .lineLimit(8)
                        if !model.reference.isEmpty {
                            Text(model.reference)
                                .font(.system(size: lyricSize * 0.38, weight: .medium))
                                .foregroundStyle(.white.opacity(0.82))
                        }
                    }
                    .padding(.horizontal, geo.size.width * 0.08)
                }
                if !model.blackout {
                    logoLayer(in: geo.size, lyricSize: lyricSize)
                        .opacity(model.logo ? model.logoOpacity : 0)
                        .animation(.easeInOut(duration: max(0, model.logoFade)), value: model.logo)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    @ViewBuilder
    private var backdrop: some View {
            if model.blackout || model.clearBackground {
                Color.black
            } else if model.usesLiveMotion, let surface {
                MotionPlate(surface: surface)
            } else if let path = model.backgroundImagePath, !MediaKind.isVideo(path), let image = NSImage(contentsOfFile: path) {
                fittedBackground(image)
            } else {
                LinearGradient(colors: [model.top.color, model.bottom.color], startPoint: .top, endPoint: .bottom)
            }
    }

    @ViewBuilder
    private func fittedBackground(_ image: NSImage) -> some View {
        switch model.backgroundScale {
        case "fit":
            Image(nsImage: image).resizable().scaledToFit()
        case "stretch":
            Image(nsImage: image).resizable().frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            Image(nsImage: image).resizable().scaledToFill()
        }
    }

    private func logoLayer(in size: CGSize, lyricSize: CGFloat) -> some View {
        let width = max(1, size.width * model.logoScale)
        let height = max(1, size.height * model.logoScale)
        return Group {
            if let path = model.logoImagePath, let image = NSImage(contentsOfFile: path) {
                Image(nsImage: image).resizable().scaledToFit()
            } else if model.logo || model.logoImagePath != nil {
                logoMark(size: lyricSize)
            }
        }
        .frame(width: width, height: height)
        .position(x: size.width * model.logoX + width / 2, y: size.height * model.logoY + height / 2)
    }

    private func logoMark(size: CGFloat) -> some View {
        VStack(spacing: size * 0.35) {
            ZStack {
                RoundedRectangle(cornerRadius: 2).frame(width: size * 0.12, height: size * 0.72)
                RoundedRectangle(cornerRadius: 2).frame(width: size * 0.48, height: size * 0.12).offset(y: -size * 0.12)
            }
            .foregroundStyle(.white)
            Text(model.logoText.isEmpty ? "Logo" : model.logoText)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
        }
    }
}

final class AudienceController: NSObject, ObservableObject, NSWindowDelegate {
    private var window: NSWindow?
    private var host: NSHostingView<AudienceFrame>?
    private(set) var tookPhysicalDisplay = false

    func open() {
        if window == nil { makeWindow() }
        _ = place(displayID: nil)
        window?.orderFront(nil)
    }

    func sync(_ model: AudienceModel, surface: IOSurface? = nil) {
        if window == nil { open() }
        host?.rootView = AudienceFrame(model: model, surface: model.usesLiveMotion ? surface : nil)
    }

    /// Returns false when a physical display was requested and refused.
    @discardableResult
    func place(displayID: String?) -> Bool {
        if window == nil { makeWindow() }
        let keep = AudiencePlacement.keepDisplays()
        let placement = AudiencePlacement.resolve(requestedDisplayID: displayID, keepDisplays: keep)
        switch placement {
        case .windowed:
            tookPhysicalDisplay = false
            placeWindowed()
            return displayID?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false
        case .display(let id):
            guard let screen = screen(for: id) else {
                tookPhysicalDisplay = false
                placeWindowed()
                return false
            }
            tookPhysicalDisplay = true
            placeFullScreen(on: screen)
            return true
        }
    }

    func close() {
        window?.close()
        window = nil
        host = nil
        tookPhysicalDisplay = false
    }

    func windowWillClose(_ notification: Notification) {
        window = nil
        host = nil
        tookPhysicalDisplay = false
    }

    private func makeWindow() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 960, height: 540),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Audience"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let host = NSHostingView(rootView: AudienceFrame(model: .empty))
        window.contentView = host
        self.window = window
        self.host = host
    }

    private func placeWindowed() {
        guard let window else { return }
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.level = .normal
        window.setContentSize(NSSize(width: 960, height: 540))
        window.title = "Audience"
        let screen = DisplayCatalog.primaryScreen() ?? NSScreen.main
        if let screen {
            let frame = screen.visibleFrame
            let size = window.frame.size
            window.setFrameOrigin(NSPoint(x: frame.maxX - size.width - 24, y: frame.minY + 24))
        }
        window.orderFront(nil)
    }

    private func placeFullScreen(on screen: NSScreen) {
        guard let window else { return }
        window.styleMask = [.borderless]
        window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()) + 1)
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
    }

    private func screen(for id: String) -> NSScreen? {
        let info = DisplayCatalog.current().first { $0.id == id }
        guard let info else { return nil }
        return NSScreen.screens.first { screen in
            (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == info.displayID
        }
    }
}
