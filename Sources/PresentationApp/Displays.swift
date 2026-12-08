import AppKit
import CoreGraphics
import Foundation
import IOSurface
import PresentationCore

struct DisplayInfo: Identifiable, Equatable {
    var id: String
    var name: String
    var width: Int
    var height: Int
    var displayID: CGDirectDisplayID
    var builtIn: Bool = false

    var fact: ScreenFact { ScreenFact(id: id, name: name, builtIn: builtIn) }
}

enum DisplayCatalog {
    /// The built-in or origin display. A second monitor is not used for test windows.
    static func primaryScreen() -> NSScreen? {
        NSScreen.screens.first { $0.frame.origin == .zero } ?? NSScreen.main
    }

    static func current() -> [DisplayInfo] {
        var count: UInt32 = 0
        CGGetOnlineDisplayList(0, nil, &count)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(max(count, 1)))
        CGGetOnlineDisplayList(count, &ids, &count)
        return ids.prefix(Int(count)).map { id in
            let uuid: String
            if let unmanaged = CGDisplayCreateUUIDFromDisplayID(id) {
                let cf = unmanaged.takeRetainedValue()
                uuid = CFUUIDCreateString(nil, cf) as String
            } else {
                uuid = "display-\(id)"
            }
            let bounds = CGDisplayBounds(id)
            let screen = NSScreen.screens.first { screen in
                (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id
            }
            return DisplayInfo(
                id: uuid,
                name: screen?.localizedName ?? "Display \(id)",
                width: Int(bounds.width),
                height: Int(bounds.height),
                displayID: id,
                builtIn: CGDisplayIsBuiltin(id) != 0
            )
        }
    }
}

/// A window that takes a display over, set up the way Churchfront Screens does it (Apache 2.0, see
/// THIRD_PARTY_NOTICES.md): borderless, opaque black, above the menu bar and Dock, on every Space, never key.
final class OutputTakeoverWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class OutputWindows {
    private var windows: [UUID: NSWindow] = [:]
    /// Display id and frame each takeover window was placed for. When a screen changes size (an AirPlay screen
    /// often switches mode right after it joins) the window is placed again, as Churchfront Screens does.
    private var placed: [UUID: String] = [:]
    private var plates: [UUID: MotionPlateView] = [:]

    func sync(outputs: [OutputDescriptor], displays: [DisplayInfo], surface: (UUID) -> IOSurface?) {
        let wanted = Set(outputs.filter { $0.enabled && OutputWindowPolicy.needsWindow($0.kind) }.map(\.id))
        for id in windows.keys where !wanted.contains(id) {
            windows[id]?.close()
            windows[id] = nil
            plates[id] = nil
            placed[id] = nil
        }
        for output in outputs where wanted.contains(output.id) {
            let online = !OutputWindowPolicy.needsScreen(output.kind) || displays.contains { $0.id == output.displayUUID }
            if !online {
                windows[output.id]?.orderOut(nil)
                windows[output.id]?.close()
                windows[output.id] = nil
                plates[output.id] = nil
                continue
            }
            let key = placementKey(for: output, displays: displays)
            if windows[output.id] == nil || placed[output.id] != key {
                windows[output.id]?.close()
                windows[output.id] = makeWindow(for: output, displays: displays)
                placed[output.id] = key
            }
            plates[output.id]?.surface = surface(output.id)
        }
    }

    func closeAll() {
        windows.values.forEach { $0.close() }
        windows.removeAll()
        plates.removeAll()
        placed.removeAll()
    }

    private func makeWindow(for output: OutputDescriptor, displays: [DisplayInfo]) -> NSWindow {
        let keepDisplays = ProcessInfo.processInfo.environment["PRESENTATION_KEEP_DISPLAYS"] == "1"
        if !keepDisplays, OutputWindowPolicy.needsScreen(output.kind), let display = displays.first(where: { $0.id == output.displayUUID }),
           let screen = NSScreen.screens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == display.displayID }) {
            let window = OutputTakeoverWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false, screen: screen)
            window.backgroundColor = .black
            window.isOpaque = true
            window.hasShadow = false
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            window.hidesOnDeactivate = false
            window.isReleasedWhenClosed = false
            window.ignoresMouseEvents = true
            window.title = output.name
            install(output.id, frame: screen.frame, in: window)
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            return window
        }
        let window = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 960, height: 540), styleMask: [.titled, .resizable, .miniaturizable], backing: .buffered, defer: false)
        window.title = output.name
        window.isReleasedWhenClosed = false
        install(output.id, frame: window.contentView?.bounds ?? .zero, in: window)
        window.makeKeyAndOrderFront(nil)
        return window
    }

    /// The view re-reads the compositor surface 30 times a second, so the screen shows every new frame.
    private func placementKey(for output: OutputDescriptor, displays: [DisplayInfo]) -> String {
        guard OutputWindowPolicy.needsScreen(output.kind), let display = displays.first(where: { $0.id == output.displayUUID }),
              let screen = NSScreen.screens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == display.displayID }) else {
            return "window"
        }
        return "display:\(display.id):\(screen.frame)"
    }

    private func install(_ id: UUID, frame: NSRect, in window: NSWindow) {
        let view = MotionPlateView(frame: frame)
        view.layer?.contentsGravity = .resizeAspect
        view.layer?.backgroundColor = NSColor.black.cgColor
        window.contentView = view
        plates[id] = view
    }
}
