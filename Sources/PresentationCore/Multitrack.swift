import Foundation

/// One shared sample clock for every stem. Tracks cannot drift because they all read this index.
public struct MultitrackSession: Equatable {
    public static let bufferFrames = 256

    public struct Section: Equatable, Identifiable {
        public var id: String
        public var name: String
        public var startSample: Int64
        public init(id: String, name: String, startSample: Int64) {
            self.id = id
            self.name = name
            self.startSample = max(0, startSample)
        }
    }

    public struct Track: Equatable, Identifiable {
        public var id: String
        public var name: String
        public var role: String
        public var volume: Float
        public var muted: Bool
        public var solo: Bool
        public var outputPair: Int
        public var channels: Int
        public var pcm: [Float]
        public var readPosition: Int64
        public init(id: String, name: String, role: String, volume: Float = 1, muted: Bool = false, solo: Bool = false, outputPair: Int = 0, channels: Int = 1, pcm: [Float] = []) {
            self.id = id
            self.name = name
            self.role = role
            self.volume = volume
            self.muted = muted
            self.solo = solo
            self.outputPair = max(0, outputPair)
            self.channels = max(1, channels)
            self.pcm = pcm
            self.readPosition = 0
        }
    }

    public var sampleRate: Double
    public var bpm: Double?
    public var beatsPerBar: Int
    public var length: Int64
    public var sections: [Section]
    public var tracks: [Track]
    public var sample: Int64
    public var playing: Bool
    public var loopSection: Bool
    public var vamp: Bool
    public var fadeSeconds: Double
    public var fadeRemaining: Int64?
    public var queuedSectionID: String?
    public var queuedLandingSample: Int64?
    public var immediateJumps: Bool
    public var lastJumpError: Int64
    public var currentSectionName: String
    public var queuedSectionName: String
    /// Interleaved stereo for each output pair from the last render. Index is the pair number.
    public private(set) var lastPairs: [[Float]] = []
    private var hitSectionBoundary = false

    public init(sampleRate: Double = 48_000, bpm: Double? = nil, beatsPerBar: Int = 4, length: Int64 = 0) {
        self.sampleRate = sampleRate
        self.bpm = bpm
        self.beatsPerBar = max(1, beatsPerBar)
        self.length = length
        self.sections = []
        self.tracks = []
        self.sample = 0
        self.playing = false
        self.loopSection = false
        self.vamp = false
        self.fadeSeconds = 4
        self.fadeRemaining = nil
        self.queuedSectionID = nil
        self.queuedLandingSample = nil
        self.immediateJumps = false
        self.lastJumpError = 0
        self.currentSectionName = ""
        self.queuedSectionName = ""
    }

    public var barLength: Int64? {
        guard let bpm, bpm > 0 else { return nil }
        let samples = sampleRate * 60.0 / bpm * Double(beatsPerBar)
        return max(1, Int64(samples.rounded()))
    }

    public func section(at sample: Int64) -> Section? {
        var found: Section?
        for section in sections where section.startSample <= sample {
            found = section
        }
        return found
    }

    public func sectionEnd(_ section: Section) -> Int64 {
        if let next = sections.first(where: { $0.startSample > section.startSample }) {
            return next.startSample
        }
        return max(length, section.startSample)
    }

    /// The next bar line after `sample`. A playhead already on a bar line waits for the following bar.
    public func nextBar(after sample: Int64) -> Int64? {
        guard let bar = barLength else { return nil }
        let remainder = sample % bar
        if remainder == 0 { return sample + bar }
        return sample + (bar - remainder)
    }

    public mutating func queue(sectionID: String, immediate: Bool) {
        guard let target = sections.first(where: { $0.id == sectionID || $0.name.compare(sectionID, options: .caseInsensitive) == .orderedSame }) else { return }
        queuedSectionID = target.id
        queuedSectionName = target.name
        if immediate || immediateJumps {
            queuedLandingSample = sample
            performJump(to: target)
            return
        }
        if let bar = nextBar(after: sample) {
            queuedLandingSample = bar
        } else if let current = section(at: sample) {
            queuedLandingSample = sectionEnd(current)
        } else {
            queuedLandingSample = sample
        }
    }

    public mutating func releaseVamp() {
        vamp = false
    }

    public mutating func startFade() {
        let frames = max(1, Int64((fadeSeconds * sampleRate).rounded()))
        fadeRemaining = frames
    }

    /// Pull `frames` from every track at the same index. Returns the mono mix for tests.
    /// A queued jump or a loop is applied on the exact sample it is due, so the playhead is not left a buffer late.
    @discardableResult
    public mutating func render(frames: Int) -> [Float] {
        guard frames > 0 else { return [] }
        let pairCount = (tracks.map(\.outputPair).max() ?? 0) + 1
        let pairLength = frames * 2
        if lastPairs.count != pairCount || lastPairs.first?.count != pairLength {
            lastPairs = Array(repeating: [Float](repeating: 0, count: pairLength), count: pairCount)
        } else {
            for index in lastPairs.indices {
                for sampleIndex in lastPairs[index].indices { lastPairs[index][sampleIndex] = 0 }
            }
        }
        var mix = [Float](repeating: 0, count: frames)
        var cursor = 0
        while cursor < frames {
            guard playing else {
                markReads(at: sample)
                break
            }
            if queued() != nil, landingDistance() == 0, let target = queued() {
                performJump(to: target)
                continue
            }
            if hitSectionBoundary, wrapIfNeeded() { continue }
            if fadeRemaining == 0 {
                playing = false
                fadeRemaining = nil
                markReads(at: sample)
                break
            }
            let room = frames - cursor
            let limit = Int(upcomingBoundary() ?? Int64(room))
            let step = min(room, max(0, limit))
            guard step > 0 else { break }
            mixRange(&mix, from: cursor, count: step)
            cursor += step
        }
        currentSectionName = section(at: sample)?.name ?? currentSectionName
        return mix
    }

    private func queued() -> Section? {
        guard let queuedSectionID else { return nil }
        return sections.first { $0.id == queuedSectionID }
    }

    /// Samples until the queued jump should fire. Zero means fire now.
    private func landingDistance() -> Int64? {
        guard queued() != nil, let due = queuedLandingSample else { return nil }
        return max(0, due - sample)
    }

    private func upcomingBoundary() -> Int64? {
        var best: Int64?
        func consider(_ value: Int64) {
            if best == nil || value < best! { best = value }
        }
        if let landing = landingDistance() { consider(landing) }
        if (loopSection || vamp) && queuedSectionID == nil, let current = section(at: sample) {
            consider(max(0, sectionEnd(current) - sample))
        }
        if let fadeRemaining { consider(fadeRemaining) }
        return best
    }

    /// Repeat the section we just finished. A queued jump wins, so this stays false while a jump is waiting on this same sample.
    private mutating func wrapIfNeeded() -> Bool {
        guard (loopSection || vamp), queuedSectionID == nil else {
            hitSectionBoundary = false
            return false
        }
        hitSectionBoundary = false
        if let index = sections.firstIndex(where: { $0.startSample == sample }), index > 0 {
            sample = sections[index - 1].startSample
            markReads(at: sample)
            return true
        }
        if sample >= length, length > 0, let current = section(at: max(0, length - 1)) {
            sample = current.startSample
            markReads(at: sample)
            return true
        }
        return false
    }

    private mutating func mixRange(_ mix: inout [Float], from offset: Int, count: Int) {
        let anySolo = tracks.contains { $0.solo }
        let gain = fadeGain()
        for trackIndex in tracks.indices {
            let track = tracks[trackIndex]
            let audible = !track.muted && (!anySolo || track.solo)
            let available = track.pcm.count / track.channels
            let pair = track.outputPair
            for frame in 0..<count {
                let index = sample + Int64(frame)
                var left: Float = 0
                var right: Float = 0
                if index >= 0, index < available {
                    let base = Int(index) * track.channels
                    left = base < track.pcm.count ? track.pcm[base] : 0
                    right = track.channels > 1 && base + 1 < track.pcm.count ? track.pcm[base + 1] : left
                }
                let value = (left + right) * 0.5 * track.volume * gain
                if audible {
                    mix[offset + frame] += value
                    if pair < lastPairs.count {
                        let at = (offset + frame) * 2
                        if at + 1 < lastPairs[pair].count {
                            lastPairs[pair][at] += left * track.volume * gain
                            lastPairs[pair][at + 1] += right * track.volume * gain
                        }
                    }
                }
            }
            tracks[trackIndex].readPosition = sample
        }
        sample += Int64(count)
        hitSectionBoundary = sections.contains { $0.startSample == sample } || (length > 0 && sample >= length)
        for trackIndex in tracks.indices {
            tracks[trackIndex].readPosition = sample
        }
        if var fadeRemaining {
            fadeRemaining = max(0, fadeRemaining - Int64(count))
            self.fadeRemaining = fadeRemaining
        }
    }

    private func fadeGain() -> Float {
        guard let fadeRemaining else { return 1 }
        let total = max(1, fadeSeconds * sampleRate)
        return Float(max(0, min(1, Double(fadeRemaining) / total)))
    }

    private mutating func performJump(to target: Section) {
        lastJumpError = 0
        hitSectionBoundary = false
        sample = target.startSample
        markReads(at: sample)
        queuedSectionID = nil
        queuedSectionName = ""
        queuedLandingSample = nil
        currentSectionName = target.name
    }

    private mutating func markReads(at position: Int64) {
        for index in tracks.indices { tracks[index].readPosition = position }
    }

    public static func importSections(from arrangement: [String: Any], sampleRate: Double, length: Int64) -> [Section] {
        if let audio = arrangement["audio_sections"] as? [[String: Any]], !audio.isEmpty {
            return audio.compactMap { row in
                let name = (row["name"] as? String) ?? (row["label"] as? String) ?? ""
                guard !name.isEmpty else { return nil }
                let seconds = (row["start_seconds"] as? Double) ?? (row["start_seconds"] as? Int).map(Double.init) ?? 0
                return Section(id: (row["id"] as? String) ?? name, name: name, startSample: Int64((seconds * sampleRate).rounded()))
            }.sorted { $0.startSample < $1.startSample }
        }
        let declared = (arrangement["sections"] as? [[String: Any]] ?? []).filter { ($0["deleted_at"] as? String) == nil }
        guard !declared.isEmpty else { return [] }
        let span = max(length, 1)
        return declared.enumerated().map { index, row in
            let name = (row["label"] as? String) ?? "Section"
            let seconds = (row["start_seconds"] as? Double) ?? (row["start_seconds"] as? Int).map(Double.init)
            let start = seconds.map { Int64(($0 * sampleRate).rounded()) } ?? (span * Int64(index) / Int64(declared.count))
            return Section(id: (row["id"] as? String) ?? name, name: name, startSample: start)
        }.sorted { $0.startSample < $1.startSample }
    }
}
