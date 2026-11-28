import Foundation
import PresentationCore

extension Engine {
    func followMultitrackSection(_ name: String) {
        let wanted = ChartParser.normalizeHeader(name)
        guard let index = plan.slides.firstIndex(where: { slide in
            let label = ChartParser.normalizeHeader(slide.sectionLabel)
            return label.compare(wanted, options: .caseInsensitive) == .orderedSame
                || slide.sectionLabel.compare(name, options: .caseInsensitive) == .orderedSame
        }) else { return }
        go(to: index)
        statusLine = "Tracks moved to \(name)."
    }

    func transportJSON() -> [String: Any] {
        let shot = transport
        return [
            "playing": shot.playing,
            "sample": shot.sample,
            "length": shot.length,
            "sampleRate": shot.sampleRate,
            "seconds": shot.sampleRate > 0 ? Double(shot.sample) / shot.sampleRate : 0,
            "section": shot.section,
            "queued": shot.queued,
            "loop": shot.loop,
            "vamp": shot.vamp,
            "fadeSeconds": shot.fadeSeconds,
            "immediate": shot.immediate,
            "jumpError": shot.jumpError,
            "channelCount": shot.channelCount,
            "status": shot.status,
            "sections": shot.sections.map { ["id": $0.id, "name": $0.name, "startSample": $0.startSample] },
            "tracks": shot.tracks.map { ["id": $0.id, "name": $0.name, "role": $0.role, "volume": $0.volume, "muted": $0.muted, "solo": $0.solo, "outputPair": $0.outputPair] },
        ]
    }

    func apiTransport() -> [String: Any] { onMain { self.transportJSON() } }
    func apiTransportPlay() { onMain { do { try self.multitrack.play(); self.transport = self.multitrack.snapshot } catch { self.statusLine = error.localizedDescription } } }
    func apiTransportStop() { onMain { self.multitrack.stop(); self.transport = self.multitrack.snapshot } }
    func apiTransportJump(section: String, immediate: Bool) { onMain { self.multitrack.queue(section: section, immediate: immediate); self.transport = self.multitrack.snapshot; if immediate, let landed = self.multitrack.takePendingSection() { self.followMultitrackSection(landed) } } }
    func apiTransportLoop(_ enabled: Bool) { onMain { self.multitrack.setLoop(enabled); self.transport = self.multitrack.snapshot } }
    func apiTransportVamp(_ enabled: Bool) { onMain { self.multitrack.setVamp(enabled); self.transport = self.multitrack.snapshot } }
    func apiTransportFade(seconds: Double?) { onMain { if let seconds { self.multitrack.setFade(seconds: seconds) }; self.multitrack.startFade(); self.transport = self.multitrack.snapshot } }
    func apiTransportDemo() { onMain { self.multitrack.loadDemo(); self.transport = self.multitrack.snapshot; self.statusLine = self.transport.status } }
    func apiTransportImmediate(_ enabled: Bool) { onMain { self.multitrack.setImmediate(enabled); self.transport = self.multitrack.snapshot } }
}
