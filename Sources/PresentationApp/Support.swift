import AVFoundation
import CoreAudio
import Foundation
import IOKit.pwr_mgt
import PresentationCore

final class PowerKeepAlive {
    private var displayAssertion: IOPMAssertionID = 0
    private var systemAssertion: IOPMAssertionID = 0
    private var activity: NSObjectProtocol?

    func start() {
        if displayAssertion == 0 {
            IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Presentation outputs are live" as CFString,
                &displayAssertion
            )
        }
        if systemAssertion == 0 {
            IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Presentation outputs are live" as CFString,
                &systemAssertion
            )
        }
        if activity == nil {
            // latencyCritical keeps the process out of App Nap while outputs are live.
            activity = ProcessInfo.processInfo.beginActivity(
                options: [.userInitiated, .idleDisplaySleepDisabled, .idleSystemSleepDisabled, .suddenTerminationDisabled, .automaticTerminationDisabled, .latencyCritical],
                reason: "Live presentation outputs"
            )
        }
    }

    var isHolding: Bool { displayAssertion != 0 && systemAssertion != 0 && activity != nil }

    func stop() {
        if displayAssertion != 0 {
            IOPMAssertionRelease(displayAssertion)
            displayAssertion = 0
        }
        if systemAssertion != 0 {
            IOPMAssertionRelease(systemAssertion)
            systemAssertion = 0
        }
        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }
    }
}

enum SystemLoad {
    private static var lastCPU = host_cpu_load_info()
    private static var lastWall = CFAbsoluteTimeGetCurrent()
    private static var lastProcess = 0.0

    static func sample() -> (process: Double, system: Double) {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(CPU_STATE_MAX)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        let now = CFAbsoluteTimeGetCurrent()
        var system = 0.0
        if result == KERN_SUCCESS {
            let user = Double(info.cpu_ticks.0 &- lastCPU.cpu_ticks.0)
            let sys = Double(info.cpu_ticks.1 &- lastCPU.cpu_ticks.1)
            let idle = Double(info.cpu_ticks.2 &- lastCPU.cpu_ticks.2)
            let nice = Double(info.cpu_ticks.3 &- lastCPU.cpu_ticks.3)
            let total = user + nice + sys + idle
            if total > 0 { system = (user + nice + sys) / total * 100 }
            lastCPU = info
        }
        var process = 0.0
        var threadInfo = task_thread_times_info()
        var threadCount = mach_msg_type_number_t(MemoryLayout<task_thread_times_info>.stride / MemoryLayout<natural_t>.stride)
        let threadResult = withUnsafeMutablePointer(to: &threadInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(threadCount)) {
                task_info(mach_task_self_, task_flavor_t(TASK_THREAD_TIMES_INFO), $0, &threadCount)
            }
        }
        if threadResult == KERN_SUCCESS {
            let seconds = Double(threadInfo.user_time.seconds + threadInfo.system_time.seconds)
            let micros = Double(threadInfo.user_time.microseconds + threadInfo.system_time.microseconds) / 1_000_000
            let used = seconds + micros
            let delta = used - lastProcess
            let wall = now - lastWall
            if wall > 0 { process = delta / wall * 100 }
            lastProcess = used
        }
        lastWall = now
        return (process, system)
    }
}

enum AudioDevices {
    static func outputs() -> [(id: UInt32, name: String)] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        let object = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(object, &address, 0, nil, &size) == noErr else { return [] }
        let count = Int(size) / MemoryLayout<AudioDeviceID>.size
        var devices = [AudioDeviceID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &devices) == noErr else { return [] }
        return devices.compactMap { device in
            var streamAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyStreams,
                mScope: kAudioObjectPropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            var streamSize: UInt32 = 0
            guard AudioObjectGetPropertyDataSize(device, &streamAddress, 0, nil, &streamSize) == noErr, streamSize > 0 else {
                return nil
            }
            var name: CFString = "" as CFString
            var nameSize = UInt32(MemoryLayout<CFString>.size)
            var nameAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyDeviceNameCFString,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            let status = withUnsafeMutablePointer(to: &name) {
                AudioObjectGetPropertyData(device, &nameAddress, 0, nil, &nameSize, $0)
            }
            let title = status == noErr ? (name as String) : "Device \(device)"
            return (device, title)
        }
    }
}

final class AudioLayerPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var cue: AVAudioPCMBuffer?
    private var bed: AVAudioPCMBuffer?
    private var fadeTimer: DispatchSourceTimer?
    private(set) var playing = false
    private(set) var deviceName = "System output"
    private(set) var lastError = ""

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        cue = Self.tone(frequency: 440, seconds: 1.6, format: format, gain: 0.18)
        bed = Self.tone(frequency: 196, seconds: 4, format: format, gain: 0.08)
    }

    func play(bedLoop: Bool, fadeIn: Double) {
        guard let buffer = bedLoop ? bed : cue else { return }
        do {
            if !engine.isRunning { try engine.start() }
        } catch {
            lastError = error.localizedDescription
            return
        }
        player.stop()
        player.volume = 0
        player.scheduleBuffer(buffer, at: nil, options: bedLoop ? .loops : [], completionHandler: nil)
        player.play()
        playing = true
        ramp(to: 1, seconds: fadeIn) {
            if !bedLoop {
                self.ramp(to: 0, seconds: 0.3) {
                    self.player.stop()
                    self.playing = false
                }
            }
        }
    }

    func stop(fadeOut: Double) {
        ramp(to: 0, seconds: fadeOut) {
            self.player.stop()
            self.playing = false
        }
    }

    func select(device: AudioDeviceID) {
        let was = engine.isRunning
        engine.stop()
        var id = device
        let status = AudioUnitSetProperty(
            engine.outputNode.audioUnit!,
            kAudioOutputUnitProperty_CurrentDevice,
            kAudioUnitScope_Global,
            0,
            &id,
            UInt32(MemoryLayout<AudioDeviceID>.size)
        )
        if status != noErr {
            lastError = "Could not route audio to device \(device) (\(status))"
        } else {
            lastError = ""
            deviceName = AudioDevices.outputs().first { $0.id == device }?.name ?? deviceName
        }
        if was {
            try? engine.start()
        }
    }

    private func ramp(to target: Float, seconds: Double, completion: @escaping () -> Void) {
        fadeTimer?.cancel()
        let steps = max(1, Int(seconds / 0.03))
        let start = player.volume
        var step = 0
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: max(0.01, seconds / Double(steps)))
        timer.setEventHandler {
            step += 1
            let t = min(1, Float(step) / Float(steps))
            self.player.volume = start + (target - start) * t
            if step >= steps {
                timer.cancel()
                completion()
            }
        }
        fadeTimer = timer
        timer.resume()
    }

    private static func tone(frequency: Double, seconds: Double, format: AVAudioFormat, gain: Double) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(format.sampleRate * seconds)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        buffer.frameLength = frames
        for channel in 0..<Int(format.channelCount) {
            guard let samples = buffer.floatChannelData?[channel] else { continue }
            for index in 0..<Int(frames) {
                let time = Double(index) / format.sampleRate
                let edge = min(1, time * 12) * min(1, (seconds - time) * 12)
                samples[index] = Float(sin(2 * Double.pi * frequency * time) * gain * edge)
            }
        }
        return buffer
    }
}

final class FrameLog {
    private let handle: FileHandle?

    init(directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("frame-timing.log")
        if !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: nil)
        }
        handle = try? FileHandle(forWritingTo: url)
        handle?.seekToEndOfFile()
        write("log opened")
    }

    func write(_ line: String) {
        let text = "\(ISO8601DateFormatter().string(from: Date())) \(line)\n"
        handle?.write(Data(text.utf8))
    }
}

enum AppLocations {
    /// A double-clicked app keeps its files in Application Support. `swift run` keeps the working directory unless PRESENTATION_HOME is set.
    static func home() -> URL {
        if let path = ProcessInfo.processInfo.environment["PRESENTATION_HOME"], !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        if Bundle.main.bundleURL.pathExtension == "app" {
            let url = SongCatalogStore.applicationSupportDirectory
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return url
        }
        return URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    }
}

enum HelperLocator {
    static func url(named name: String) -> URL? {
        let fileManager = FileManager.default
        let candidates = [
            Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent(name),
            URL(fileURLWithPath: fileManager.currentDirectoryPath).appendingPathComponent(".build/debug/\(name)"),
            URL(fileURLWithPath: fileManager.currentDirectoryPath).appendingPathComponent(".build/release/\(name)"),
            URL(fileURLWithPath: fileManager.currentDirectoryPath).appendingPathComponent(".build/out/Products/Debug/\(name)"),
            URL(fileURLWithPath: fileManager.currentDirectoryPath).appendingPathComponent(".build/out/Products/Release/\(name)"),
        ]
        return candidates.compactMap { $0 }.first { fileManager.isExecutableFile(atPath: $0.path) }
    }
}

final class IsolatedNDIProcess {
    let label: String
    private let executable: URL
    private let arguments: [String]
    private var process: Process?
    private(set) var restarts = 0
    private var launchedAt = Date()
    var onLog: (String) -> Void = { _ in }

    init(label: String, executable: URL, arguments: [String]) {
        self.label = label
        self.executable = executable
        self.arguments = arguments
    }

    var isRunning: Bool { process?.isRunning == true }

    func start() {
        guard process?.isRunning != true else { return }
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.qualityOfService = .userInteractive
        let pipe = Pipe()
        process.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            self?.onLog(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        do {
            try process.run()
            self.process = process
            launchedAt = Date()
        } catch {
            onLog("failed to start \(label): \(error.localizedDescription)")
        }
    }

    func restart(reason: String, reset: () -> Void) {
        onLog("restarting \(label): \(reason)")
        stopProcess()
        reset()
        restarts += 1
        start()
    }

    func stop() {
        stopProcess()
    }

    private func stopProcess() {
        guard let process else { return }
        if process.isRunning {
            process.terminate()
            let deadline = Date().addingTimeInterval(0.4)
            while process.isRunning && Date() < deadline {
                usleep(20_000)
            }
            if process.isRunning { process.interrupt() }
        }
        self.process = nil
    }

    func shouldRestart(heartbeatNanoseconds: UInt64, nowNanoseconds: UInt64) -> String? {
        if process?.isRunning != true { return "process exited" }
        if Date().timeIntervalSince(launchedAt) < 3 { return nil }
        if heartbeatNanoseconds == 0 { return "no heartbeat" }
        if nowNanoseconds > heartbeatNanoseconds && nowNanoseconds - heartbeatNanoseconds > 1_000_000_000 {
            return "heartbeat stalled"
        }
        return nil
    }
}
