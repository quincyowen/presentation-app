import AVFoundation
import CoreAudio
import Foundation
import PresentationCore

struct TransportSnapshot: Equatable {
    var sample: Int64 = 0
    var length: Int64 = 0
    var sampleRate: Double = 48_000
    var playing = false
    var section = ""
    var queued = ""
    var loop = false
    var vamp = false
    var fadeSeconds = 4.0
    var immediate = false
    var jumpError: Int64 = 0
    var sections: [MultitrackSession.Section] = []
    var tracks: [TransportTrack] = []
    var deviceName = ""
    var channelCount = 2
    var status = ""
}

struct TransportTrack: Equatable, Identifiable {
    var id: String
    var name: String
    var role: String
    var volume: Float
    var muted: Bool
    var solo: Bool
    var outputPair: Int
}

/// Plays every stem from one sample clock and writes each track into a channel pair.
final class MultitrackPlayer {
    private let engine = AVAudioEngine()
    private var source: AVAudioSourceNode?
    private let lock = NSLock()
    private var session = MultitrackSession()
    private var pendingSection: String?
    private var followedSection = ""
    private(set) var snapshot = TransportSnapshot()
    var deviceID: AudioDeviceID?

    func loadDemo() {
        let rate = 48_000.0
        let bpm = 120.0
        let bar = Int(rate * 60.0 / bpm * 4.0)
        let length = bar * 16
        var click = [Float](repeating: 0, count: length)
        let beat = bar / 4
        var cursor = 0
        while cursor < length {
            let accent: Float = cursor % bar == 0 ? 0.9 : 0.35
            for offset in 0..<180 where cursor + offset < length {
                click[cursor + offset] = accent * Float(180 - offset) / 180
            }
            cursor += beat
        }
        var guide = [Float](repeating: 0, count: length)
        var stem = [Float](repeating: 0, count: length)
        var low = [Float](repeating: 0, count: length)
        for index in 0..<length {
            let time = Double(index) / rate
            guide[index] = Float(sin(2 * Double.pi * 440 * time) * 0.18)
            stem[index] = Float(sin(2 * Double.pi * 220 * time) * 0.22)
            low[index] = Float(sin(2 * Double.pi * 110 * time) * 0.2)
        }
        var next = MultitrackSession(sampleRate: rate, bpm: bpm, beatsPerBar: 4, length: Int64(length))
        next.sections = [
            .init(id: "intro", name: "Intro", startSample: 0),
            .init(id: "verse", name: "Verse 1", startSample: Int64(bar * 4)),
            .init(id: "verse2", name: "Verse 2", startSample: Int64(bar * 8)),
            .init(id: "verse3", name: "Verse 3", startSample: Int64(bar * 12)),
        ]
        next.tracks = [
            .init(id: "click", name: "Click", role: "click", outputPair: 0, pcm: click),
            .init(id: "guide", name: "Guide", role: "guide", outputPair: 0, pcm: guide),
            .init(id: "pad", name: "Pad", role: "stem", outputPair: 1, pcm: stem),
            .init(id: "bass", name: "Bass", role: "stem", outputPair: 1, pcm: low),
        ]
        next.fadeSeconds = 4
        lock.lock()
        session = next
        pendingSection = nil
        followedSection = ""
        lock.unlock()
        refreshSnapshot(status: "Loaded a click, a guide, and two stems.")
    }

    func loadFiles(_ urls: [URL], arrangement: [String: Any]?) throws {
        guard let first = urls.first else { return }
        let probe = try AVAudioFile(forReading: first)
        let rate = probe.fileFormat.sampleRate
        var tracks: [MultitrackSession.Track] = []
        var longest = 0
        for url in urls {
            let file = try AVAudioFile(forReading: url)
            let frames = Int(file.length)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(frames)) else { continue }
            try file.read(into: buffer)
            let channels = Int(file.processingFormat.channelCount)
            var pcm: [Float] = []
            pcm.reserveCapacity(frames * max(1, channels))
            if let channelsData = buffer.floatChannelData {
                for frame in 0..<frames {
                    for channel in 0..<channels {
                        pcm.append(channelsData[channel][frame])
                    }
                }
            }
            let name = url.deletingPathExtension().lastPathComponent
            let role = name.lowercased().contains("click") ? "click" : (name.lowercased().contains("guide") ? "guide" : "stem")
            let pair = role == "stem" ? 1 : 0
            tracks.append(.init(id: name, name: name, role: role, outputPair: pair, channels: max(1, channels), pcm: pcm))
            longest = max(longest, frames)
        }
        var next = MultitrackSession(sampleRate: rate, bpm: arrangement?["bpm"] as? Double, beatsPerBar: 4, length: Int64(longest))
        if let arrangement {
            next.sections = MultitrackSession.importSections(from: arrangement, sampleRate: rate, length: Int64(longest))
        }
        next.tracks = tracks
        lock.lock()
        session = next
        lock.unlock()
        refreshSnapshot(status: "Loaded \(tracks.count) tracks.")
    }

    func play() throws {
        if !engine.isRunning { try startEngine() }
        lock.lock()
        session.playing = true
        lock.unlock()
        refreshSnapshot(status: "Playing.")
    }

    func stop() {
        lock.lock()
        session.playing = false
        session.sample = 0
        session.fadeRemaining = nil
        for index in session.tracks.indices { session.tracks[index].readPosition = 0 }
        lock.unlock()
        engine.stop()
        refreshSnapshot(status: "Stopped.")
    }

    func queue(section: String, immediate: Bool) {
        lock.lock()
        session.queue(sectionID: section, immediate: immediate)
        let landed = session.currentSectionName
        if immediate || session.immediateJumps {
            pendingSection = landed
        }
        lock.unlock()
        refreshSnapshot(status: immediate ? "Jumped." : "Queued \(section).")
    }

    func setLoop(_ enabled: Bool) {
        lock.lock(); session.loopSection = enabled; lock.unlock()
        refreshSnapshot(status: enabled ? "Looping the section." : "Loop off.")
    }

    func setVamp(_ enabled: Bool) {
        lock.lock()
        session.vamp = enabled
        if !enabled { session.releaseVamp() }
        lock.unlock()
        refreshSnapshot(status: enabled ? "Vamp is holding the section." : "Vamp released.")
    }

    func setFade(seconds: Double) {
        lock.lock()
        session.fadeSeconds = max(0.2, seconds)
        lock.unlock()
        refreshSnapshot(status: "Fade is \(seconds) seconds.")
    }

    func startFade() {
        lock.lock(); session.startFade(); lock.unlock()
        refreshSnapshot(status: "Fading out.")
    }

    func setImmediate(_ enabled: Bool) {
        lock.lock(); session.immediateJumps = enabled; lock.unlock()
        refreshSnapshot(status: enabled ? "Jumps are immediate." : "Jumps wait for the bar or the section end.")
    }

    func updateTrack(id: String, volume: Float? = nil, muted: Bool? = nil, solo: Bool? = nil, outputPair: Int? = nil) {
        lock.lock()
        if let index = session.tracks.firstIndex(where: { $0.id == id }) {
            if let volume { session.tracks[index].volume = volume }
            if let muted { session.tracks[index].muted = muted }
            if let solo { session.tracks[index].solo = solo }
            if let outputPair { session.tracks[index].outputPair = outputPair }
        }
        lock.unlock()
        refreshSnapshot(status: snapshot.status)
    }

    func moveSection(id: String, startSample: Int64) {
        lock.lock()
        if let index = session.sections.firstIndex(where: { $0.id == id }) {
            session.sections[index].startSample = max(0, startSample)
            session.sections.sort { $0.startSample < $1.startSample }
        }
        lock.unlock()
        refreshSnapshot(status: "Section marker moved.")
    }

    func takePendingSection() -> String? {
        lock.lock()
        let value = pendingSection
        pendingSection = nil
        lock.unlock()
        return value
    }

    func refreshSnapshot(status: String) {
        lock.lock()
        let sample = session.sample
        let length = session.length
        let rate = session.sampleRate
        let playing = session.playing
        let section = session.currentSectionName
        let queued = session.queuedSectionName
        let loop = session.loopSection
        let vamp = session.vamp
        let fade = session.fadeSeconds
        let immediate = session.immediateJumps
        let jumpError = session.lastJumpError
        let sections = session.sections
        let tracks = session.tracks.map { TransportTrack(id: $0.id, name: $0.name, role: $0.role, volume: $0.volume, muted: $0.muted, solo: $0.solo, outputPair: $0.outputPair) }
        lock.unlock()
        snapshot = TransportSnapshot(
            sample: sample,
            length: length,
            sampleRate: rate,
            playing: playing,
            section: section,
            queued: queued,
            loop: loop,
            vamp: vamp,
            fadeSeconds: fade,
            immediate: immediate,
            jumpError: jumpError,
            sections: sections,
            tracks: tracks,
            deviceName: snapshot.deviceName,
            channelCount: snapshot.channelCount,
            status: status
        )
    }

    func poll() {
        lock.lock()
        let name = session.currentSectionName
        let playing = session.playing
        if playing, !name.isEmpty, name != followedSection {
            followedSection = name
            pendingSection = name
        }
        snapshot.sample = session.sample
        snapshot.playing = playing
        snapshot.section = name
        snapshot.queued = session.queuedSectionName
        snapshot.loop = session.loopSection
        snapshot.vamp = session.vamp
        snapshot.jumpError = session.lastJumpError
        snapshot.length = session.length
        lock.unlock()
    }

    private func startEngine() throws {
        if let source { engine.detach(source) }
        if let deviceID { select(device: deviceID) }
        let output = engine.outputNode
        let format = output.outputFormat(forBus: 0)
        snapshot.channelCount = Int(format.channelCount)
        let node = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, abl -> OSStatus in
            self?.pull(Int(frameCount), abl)
            return noErr
        }
        source = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.connect(engine.mainMixerNode, to: output, format: format)
        try engine.start()
    }

    private func select(device: AudioDeviceID) {
        guard let unit = engine.outputNode.audioUnit else { return }
        var id = device
        AudioUnitSetProperty(unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &id, UInt32(MemoryLayout<AudioDeviceID>.size))
    }

    private func pull(_ frames: Int, _ abl: UnsafeMutablePointer<AudioBufferList>) {
        let buffers = UnsafeMutableAudioBufferListPointer(abl)
        for buffer in buffers {
            guard let data = buffer.mData else { continue }
            memset(data, 0, Int(buffer.mDataByteSize))
        }
        lock.lock()
        _ = session.render(frames: frames)
        let pairs = session.lastPairs
        lock.unlock()
        for (pair, interleaved) in pairs.enumerated() {
            let leftIndex = pair * 2
            let rightIndex = leftIndex + 1
            guard leftIndex < buffers.count, let leftData = buffers[leftIndex].mData?.assumingMemoryBound(to: Float.self) else { continue }
            let rightData = rightIndex < buffers.count ? buffers[rightIndex].mData?.assumingMemoryBound(to: Float.self) : nil
            let framesToCopy = min(frames, interleaved.count / 2)
            for frame in 0..<framesToCopy {
                leftData[frame] += interleaved[frame * 2]
                if let rightData { rightData[frame] += interleaved[frame * 2 + 1] }
            }
        }
    }
}
