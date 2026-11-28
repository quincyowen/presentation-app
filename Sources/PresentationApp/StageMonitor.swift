import AppKit
import Foundation
import PresentationCore

/// Confidence monitor: current slide, next slide, clock, timer, and a stage-only message.
final class StageMonitor {
    private let window: NSWindow
    private let canvas = StageCanvas()
    private var placedOn: String?

    init() {
        window = NSWindow(contentRect: NSRect(x: 40, y: 40, width: 960, height: 540), styleMask: [.titled, .resizable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "Stage"
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        canvas.frame = window.contentView?.bounds ?? .zero
        canvas.autoresizingMask = [.width, .height]
        window.contentView = canvas
        window.setContentSize(NSSize(width: 960, height: 540))
        window.orderFrontRegardless()
    }

    func update(current: [String], next: [String], clock: String, timer: String, overrun: Bool, stageMessage: String) {
        canvas.current = current
        canvas.nextLines = next
        canvas.clock = clock
        canvas.timer = timer
        canvas.overrun = overrun
        canvas.stageMessage = stageMessage
        canvas.needsDisplay = true
    }

    /// Full screen on a second display. If that display goes away, come back as a window on the main screen.
    /// PRESENTATION_KEEP_DISPLAYS=1 leaves the stage as a normal window on the main screen.
    func followDisplays() {
        if ProcessInfo.processInfo.environment["PRESENTATION_KEEP_DISPLAYS"] == "1" {
            placeAsWindow()
            return
        }
        let extras = NSScreen.screens.filter { $0 != NSScreen.main }
        if let screen = extras.first {
            let id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.stringValue ?? screen.localizedName
            guard placedOn != id else { return }
            placedOn = id
            window.styleMask = [.borderless]
            window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()) + 1)
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            return
        }
        placeAsWindow()
    }

    private func placeAsWindow() {
        guard placedOn != "window" else { return }
        placedOn = "window"
        window.styleMask = [.titled, .resizable, .miniaturizable]
        window.level = .normal
        window.setContentSize(NSSize(width: 960, height: 540))
        window.title = "Stage"
        if let screen = DisplayCatalog.primaryScreen() {
            let frame = screen.visibleFrame
            window.setFrameOrigin(NSPoint(x: frame.minX + 40, y: frame.minY + 40))
        }
        window.orderFrontRegardless()
    }

    func close() {
        window.close()
    }
}

private final class StageCanvas: NSView {
    var current: [String] = []
    var nextLines: [String] = []
    var clock = ""
    var timer = ""
    var overrun = false
    var stageMessage = ""

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
        let clockText = clock as NSString
        clockText.draw(at: NSPoint(x: 36, y: bounds.height - 64), withAttributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 28, weight: .regular),
            .foregroundColor: NSColor.white,
        ])
        let timerColor = overrun ? NSColor.systemRed : NSColor.systemGreen
        let timerText = (timer.isEmpty ? "" : timer) as NSString
        let timerSize = timerText.size(withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 36, weight: .bold)])
        timerText.draw(at: NSPoint(x: bounds.width - timerSize.width - 36, y: bounds.height - 70), withAttributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 36, weight: .bold),
            .foregroundColor: timerColor,
        ])
        let body = current.joined(separator: "\n") as NSString
        body.draw(in: NSRect(x: 36, y: bounds.height * 0.34, width: bounds.width - 72, height: bounds.height * 0.48), withAttributes: [
            .font: NSFont.systemFont(ofSize: 54, weight: .semibold),
            .foregroundColor: NSColor.white,
        ])
        let nextTitle = "Next" as NSString
        nextTitle.draw(at: NSPoint(x: 36, y: 150), withAttributes: [
            .font: NSFont.systemFont(ofSize: 18, weight: .bold),
            .foregroundColor: NSColor.secondaryLabelColor,
        ])
        let upcoming = nextLines.joined(separator: "\n") as NSString
        upcoming.draw(in: NSRect(x: 36, y: 36, width: bounds.width * 0.62, height: 110), withAttributes: [
            .font: NSFont.systemFont(ofSize: 22, weight: .regular),
            .foregroundColor: NSColor.lightGray,
        ])
        if !stageMessage.isEmpty {
            let note = stageMessage as NSString
            note.draw(in: NSRect(x: bounds.width * 0.62, y: 36, width: bounds.width * 0.34, height: 110), withAttributes: [
                .font: NSFont.systemFont(ofSize: 22, weight: .semibold),
                .foregroundColor: NSColor.systemYellow,
            ])
        }
    }
}
