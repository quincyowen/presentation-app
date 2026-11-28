import CNDI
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
    private var hitSectionBoundary = false
    private var mixScratch: [Float] = []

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
    /// The clock, jump, loop, and fade run in the C mixer so the audio callback and these tests share one path.
    @discardableResult
    public mutating func render(frames: Int) -> [Float] {
        guard frames > 0 else { return [] }
        if mixScratch.count != frames {
            mixScratch = [Float](repeating: 0, count: frames)
        }
        var state = PAMixState()
        pa_mix_state_clear(&state)
        state.sample = sample
        state.length = length
        state.playing = playing ? 1 : 0
        state.loopOrVamp = (loopSection || vamp) ? 1 : 0
        state.fadeRemaining = fadeRemaining ?? -1
        state.fadeTotal = max(1, fadeSeconds * sampleRate)
        state.jumpError = lastJumpError
        state.hitBoundary = hitSectionBoundary ? 1 : 0
        state.landingSample = queuedLandingSample ?? Int64.max
        if let queuedSectionID, let index = sections.firstIndex(where: { $0.id == queuedSectionID }) {
            state.landingTarget = Int32(index)
        } else {
            state.landingTarget = -1
            state.landingSample = Int64.max
        }
        let sectionCount = min(sections.count, Int(PA_MIX_SECTIONS))
        state.sectionCount = Int32(sectionCount)
        for index in 0..<sectionCount {
            pa_mix_state_set_section(&state, Int32(index), sections[index].startSample)
        }
        let trackCount = min(tracks.count, Int(PA_MIX_TRACKS))
        let anySolo = tracks.contains { $0.solo }
        mixScratch.withUnsafeMutableBufferPointer { mix in
            if let base = mix.baseAddress {
                memset(base, 0, mix.count * MemoryLayout<Float>.size)
            }
            withUnsafeTemporaryAllocation(of: PAMixTrack.self, capacity: max(trackCount, 1)) { buffer in
                func bind(_ index: Int) {
                    if index == trackCount {
                        pa_mix_render(&state, buffer.baseAddress, Int32(trackCount), Int32(frames), mix.baseAddress, nil, nil, 0)
                        return
                    }
                    tracks[index].pcm.withUnsafeBufferPointer { pcm in
                        let channels = max(1, tracks[index].channels)
                        let audible = !tracks[index].muted && (!anySolo || tracks[index].solo)
                        buffer[index] = PAMixTrack(
                            pcm: pcm.baseAddress,
                            frameCount: Int32(pcm.count / channels),
                            channels: Int32(channels),
                            outputPair: Int32(tracks[index].outputPair),
                            volume: tracks[index].volume,
                            audible: audible ? 1 : 0
                        )
                        bind(index + 1)
                    }
                }
                bind(0)
            }
        }
        sample = state.sample
        playing = state.playing != 0
        fadeRemaining = state.fadeRemaining >= 0 ? state.fadeRemaining : nil
        lastJumpError = state.jumpError
        hitSectionBoundary = state.hitBoundary != 0
        if state.landingSample == Int64.max {
            queuedSectionID = nil
            queuedSectionName = ""
            queuedLandingSample = nil
        }
        currentSectionName = section(at: sample)?.name ?? currentSectionName
        markReads(at: sample)
        return mixScratch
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
