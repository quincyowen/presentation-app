import AppKit
import Foundation
import PresentationCore

struct ServiceTimer: Equatable {
    var name: String
    var mode: String
    var started: Date
    var seconds: TimeInterval
    var until: Date?

    func reading(at now: Date) -> (text: String, overrun: Bool) {
        let remaining: TimeInterval
        switch mode {
        case "elapsed":
            remaining = now.timeIntervalSince(started)
            return (ServiceTimer.format(remaining), false)
        case "until":
            remaining = (until ?? now).timeIntervalSince(now)
        default:
            remaining = seconds - now.timeIntervalSince(started)
        }
        return (ServiceTimer.format(remaining), remaining < 0)
    }

    static func format(_ interval: TimeInterval) -> String {
        let sign = interval < 0 ? "-" : ""
        let magnitude = interval < 0 ? abs(interval).rounded(.up) : abs(interval).rounded(.down)
        let total = Int(magnitude)
        return String(format: "%@%d:%02d", sign, total / 60, total % 60)
    }
}

extension Engine {
    func installSessionObservers() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screenLocked = true
            self?.log.write("screen slept; NDI and the compositor keep running")
            self?.statusLine = "The screen slept. Outputs stay live."
        }
        center.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screenLocked = false
            self?.log.write("screen woke")
            self?.displaysChanged()
        }
        center.addObserver(forName: NSWorkspace.sessionDidResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screenLocked = true
            self?.log.write("session locked or switched; outputs stay live")
        }
        center.addObserver(forName: NSWorkspace.sessionDidBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screenLocked = false
        }
    }

    func refreshStage() {
        let current = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].lines : []
        let upcoming = plan.slides.indices.contains(previewIndex) ? plan.slides[previewIndex].lines : []
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        let reading = serviceTimers.first?.reading(at: Date())
        stage.update(
            current: current,
            next: upcoming,
            clock: formatter.string(from: Date()),
            timer: reading?.text ?? "",
            overrun: reading?.overrun ?? false,
            stageMessage: stageMessage
        )
    }

    func tickAutoAdvance() {
        guard autoAdvanceSeconds > 0 else { autoAdvanceElapsed = 0; return }
        autoAdvanceElapsed += 0.25
        if autoAdvanceElapsed >= autoAdvanceSeconds {
            autoAdvanceElapsed = 0
            next()
        }
    }

    func startTimer(name: String, mode: String, seconds: TimeInterval, until: Date?) {
        serviceTimers.removeAll { $0.name.caseInsensitiveCompare(name) == .orderedSame }
        serviceTimers.append(ServiceTimer(name: name, mode: mode, started: Date(), seconds: seconds, until: until))
        refreshStage()
        statusLine = "Timer \(name) is running."
    }

    func clearTimer(name: String) {
        if name.isEmpty { serviceTimers.removeAll() }
        else { serviceTimers.removeAll { $0.name.caseInsensitiveCompare(name) == .orderedSame } }
        refreshStage()
    }

    func showFilledMessage(template: String, fields: [String: String]) {
        var text = template
        for (key, value) in fields {
            text = text.replacingOccurrences(of: "{\(key)}", with: value)
        }
        message = text
        cleared.remove(.messages)
        publishSnapshot()
        statusLine = text
    }

    func showProp(_ name: String) {
        switch name.lowercased() {
        case "clear", "none":
            overlay = ""
            cleared.insert(.overlay)
        case "logo":
            overlay = plan.organizationName
            cleared.remove(.overlay)
        case "sermon", "title":
            overlay = plan.title
            cleared.remove(.overlay)
        default:
            overlay = name
            cleared.remove(.overlay)
        }
        publishSnapshot()
        statusLine = overlay.isEmpty ? "Overlay cleared." : "Overlay: \(overlay)"
    }

    func displayAttached(_ output: OutputDescriptor) -> Bool {
        guard output.kind == .physicalDisplay, let uuid = output.displayUUID, !uuid.isEmpty else { return true }
        return displays.contains { $0.id == uuid }
    }

    func timerJSON() -> [[String: Any]] {
        let now = Date()
        return serviceTimers.map { timer in
            let reading = timer.reading(at: now)
            return ["name": timer.name, "mode": timer.mode, "text": reading.text, "overrun": reading.overrun]
        }
    }

    func apiCameras() -> [[String: Any]] {
        onMain { CameraFeed.devices().map { ["id": $0.id, "name": $0.name, "kind": "avFoundation"] } }
    }
    func apiDisplays() -> [[String: Any]] {
        onMain { self.displays.map { ["id": $0.id, "name": $0.name, "width": $0.width, "height": $0.height] } }
    }
    func apiSimulateDisplays(offline: [String]) {
        onMain {
            self.simulatedOfflineDisplays = Set(offline)
            self.displaysChanged()
        }
    }
    func apiSetAlphaMode(output: UUID, mode: String) {
        onMain {
            guard let index = self.outputs.firstIndex(where: { $0.id == output }) else { return }
            self.outputs[index].alphaMode = AlphaMode(rawValue: mode) ?? .straight
            self.publishSnapshot()
            self.saveConfig()
        }
    }
    func apiNoteScreenLock(_ locked: Bool) {
        onMain {
            self.screenLocked = locked
            self.log.write(locked ? "screen lock simulated; outputs stay live" : "screen lock cleared")
            self.publishSnapshot()
        }
    }
    func apiStartTimer(_ body: [String: Any]) {
        onMain {
            let name = body["name"] as? String ?? "Timer"
            let mode = body["mode"] as? String ?? "countdown"
            let seconds = body["seconds"] as? Double ?? Double(body["seconds"] as? Int ?? 0)
            var until: Date?
            if let text = body["until"] as? String {
                let formatter = ISO8601DateFormatter()
                until = formatter.date(from: text)
            }
            self.startTimer(name: name, mode: mode, seconds: seconds, until: until)
        }
    }
    func apiClearTimer(_ name: String) { onMain { self.clearTimer(name: name) } }
    func apiShowFilledMessage(template: String, fields: [String: String]) {
        onMain { self.showFilledMessage(template: template, fields: fields) }
    }
    func apiShowProp(_ name: String) { onMain { self.showProp(name) } }
    func apiSetStageMessage(_ text: String) { onMain { self.stageMessage = text; self.refreshStage() } }
    func apiSetAutoAdvance(_ seconds: Double) { onMain { self.autoAdvanceSeconds = max(0, seconds); self.autoAdvanceElapsed = 0 } }
}
