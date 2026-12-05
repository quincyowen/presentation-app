import AppKit
import Foundation
import PresentationCore
import SwiftUI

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

    /// Tests set PRESENTATION_KEEP_DISPLAYS so this window stays off the physical screens.
    func followDisplays() {
        let keep = ProcessInfo.processInfo.environment["PRESENTATION_KEEP_DISPLAYS"] == "1"
        if keep {
            place(keepDisplays: true, screenX: 0, screenY: 0)
            return
        }
        let frame = DisplayCatalog.primaryScreen()?.visibleFrame ?? .zero
        place(keepDisplays: false, screenX: frame.minX, screenY: frame.minY)
    }

    private func place(keepDisplays: Bool, screenX: CGFloat, screenY: CGFloat) {
        let key = keepDisplays ? "offscreen" : "window"
        guard placedOn != key else { return }
        placedOn = key
        window.styleMask = [.titled, .resizable, .miniaturizable]
        window.level = .normal
        window.setContentSize(NSSize(width: 960, height: 540))
        window.title = "Stage"
        let origin = StagePlacement.origin(keepDisplays: keepDisplays, screenX: screenX, screenY: screenY)
        window.setFrameOrigin(NSPoint(x: origin.x, y: origin.y))
        if StagePlacement.ordersOnScreen(keepDisplays: keepDisplays) {
            window.orderFrontRegardless()
        } else {
            window.orderOut(nil)
        }
    }

    func close() {
        window.close()
    }
}

struct StageScreen: View {
    var board: StageBoard

    var body: some View {
        ZStack {
            Color.black
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(board.clock)
                        .font(.system(size: 28, weight: .regular, design: .monospaced))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(board.timer.isEmpty ? " " : board.timer)
                        .font(.system(size: 36, weight: .bold, design: .monospaced))
                        .foregroundStyle(board.overrun ? Color.red : Color.green)
                }
                Text(board.current.joined(separator: "\n"))
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Next").font(.headline).foregroundStyle(.white.opacity(0.7))
                        Text(board.upcoming.joined(separator: "\n"))
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    Spacer()
                    if !board.message.isEmpty {
                        Text(board.message)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.yellow)
                            .frame(maxWidth: 280, alignment: .leading)
                    }
                }
            }
            .padding(28)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Stage. \(board.clock). \(board.current.joined(separator: " ")). Next \(board.upcoming.joined(separator: " ")). \(board.message)")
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
