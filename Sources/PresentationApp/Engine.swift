import AppKit
import AVFoundation
import CNDI
import CoreAudio
import Foundation
import IOSurface
import PresentationCore

final class Engine: ObservableObject, ShowControl {
    @Published var plan: ServicePlan
    @Published var linesPerSlide = 2
    @Published var liveIndex = 0
    @Published var previewIndex = 1
    @Published var outputs: [OutputDescriptor] = []
    @Published var presets: [OutputPreset] = PresetLibrary.builtIns()
    @Published var styles = StyleLibrary.standard()
    @Published var transitions: [LayerKind: TransitionHook] = Dictionary(uniqueKeysWithValues: LayerKind.allCases.map { ($0, .cut) })
    @Published var cleared: Set<LayerKind> = []
    @Published var announcement = "Welcome"
    @Published var overlay = "Live"
    @Published var message = ""
    @Published var maskEnabled = false
    @Published var maskInset = 0.08
    @Published var input = LiveInputSelection.empty
    @Published var sources: [PASourceInfo] = []
    @Published var displays: [DisplayInfo] = []
    @Published var plugins: [PluginProbeResult] = []
    @Published var audioDevices: [(id: UInt32, name: String)] = []
    @Published var audioPlaying = false
    @Published var audioDeviceName = "System output"
    @Published var stats = CompositorStats()
    @Published var processCPU = 0.0
    @Published var systemCPU = 0.0
    @Published var statusLine = "Starting"
    @Published var hx3Status = "requires NDI Advanced licence"
    @Published var controlPort: UInt16 = 0
    @Published var planningCenterAccount = ""
    @Published var frameToken = 0
    @Published var restarts: [UUID: Int] = [:]
    @Published var sundayLock = false
    @Published var checklist: [ServiceCheck] = []
    @Published var networkWarning = ""
    @Published var bibleNames: [String] = []
    @Published var scriptureTranslation = "KJV"
    @Published var scriptureMaxCharacters = 0
    @Published var recoveredNote = ""
    @Published var workspaceSlug = "sunday-services"
    @Published var editableSongs: [EditableSong] = []
    @Published var editableItems: [EditableItem] = []
    @Published var pendingChanges: [PendingLibraryChange] = []
    @Published var planningAppURL = ""
    @Published var planningCenterConnected = false
    @Published var sourceNotes: [String] = []
    @Published var cloudFolder = ""
    var planningCenterExpectedState = ""
    @Published var powerpointKeepsPictures = true
    @Published var transport = TransportSnapshot()
    @Published var catalog = SongCatalog.empty()
    @Published var showingLogo = false
    @Published var bin = MediaLibrary()
    let mediaLibrary = MediaLibraryService(root: SongCatalogStore.applicationSupportDirectory)
    /// The song library owns the service order until an operator imports a planning bundle.
    var catalogOwnsService = false
    let multitrack = MultitrackPlayer()
    let media = MediaFeed()
    private var appliedLinesPerSlide = 2
    var operatorReady = false
    let launchedAt = Date()
    var airPlayWaitingDisplays: Set<String>?

    let home: URL
    private let compositor: Compositor

    func previewSurface(id: UUID) -> IOSurface? {
        compositor.previewSurface(id: id)
    }

    func motionSurface() -> IOSurface {
        compositor.backgroundIOSurface()
    }

    func playCue() {
        audio.play(bedLoop: false, fadeIn: 0.2)
        audioPlaying = true
        cleared.remove(.audio)
    }

    func playBed() {
        audio.play(bedLoop: true, fadeIn: 0.8)
        audioPlaying = true
        cleared.remove(.audio)
    }
    private let power = PowerKeepAlive()
    let camera = CameraFeed()
    let stage = StageMonitor()
    var simulatedOfflineDisplays: Set<String> = []
    var screenLocked = false
    var stageMessage = ""
    var serviceTimers: [ServiceTimer] = []
    var autoAdvanceSeconds = 0.0
    var autoAdvanceElapsed = 0.0
    var displayCallback: CGDisplayReconfigurationCallBack?
    private let audio = AudioLayerPlayer()
    private let windows = OutputWindows()
    private let server: ControlServer
    let advertiser = BoothAdvertiser()
    private let router = ControlRouter()
    let log: FrameLog
    private var senders: [UUID: SenderSlot] = [:]
    private var receiver: ReceiverSlot?
    private var finder: OpaquePointer?
    private var timers: [Timer] = []
    private var shuttingDown = false
    private var autoLoopback = true
    var pairingTokenStore = ""
    var pairingCodeStore = ""

    init() throws {
        home = AppLocations.home()
        plan = SamplePlan.make(linesPerSlide: 2)
        compositor = try Compositor()
        compositor.attachMedia(media)
        log = FrameLog(directory: home.appendingPathComponent("logs"))
        server = ControlServer(router: router)
        router.control = self
        router.mediaLibrary = mediaLibrary
        wireMediaLibrary()
        bin = mediaLibrary.snapshot()
        if plan.slides.count > 1 { previewIndex = 1 }
        loadOrCreateOutputs()
        autoLoopback = false
        displays = DisplayCatalog.current()
        audioDevices = AudioDevices.outputs()
        audioDeviceName = audio.deviceName
        hx3Status = String(cString: pa_ndi_hx3_status())
        power.start()
        compositor.start()
        var startupNotes: [String] = []
        do {
            try startReceiver()
        } catch {
            startupNotes.append(error.localizedDescription)
            log.write("receiver: \(error.localizedDescription)")
        }
        for output in outputs where output.kind == .ndiFull && output.enabled {
            do {
                try startSender(output)
            } catch {
                startupNotes.append("\(output.name): \(error.localizedDescription)")
                log.write("sender \(output.name): \(error.localizedDescription)")
            }
        }
        let port = try server.start(preferredPort: UInt16(ProcessInfo.processInfo.environment["PRESENTATION_PORT"] ?? "8742") ?? 8742)
        controlPort = port
        try? "\(port)".write(to: runFile("port"), atomically: true, encoding: .utf8)
        advertiser.start(name: "Presentation", port: Int(port))
        statusLine = "Control API on port \(port)"
        if !startupNotes.isEmpty {
            statusLine += " · " + startupNotes.joined(separator: " ")
        }
        log.write("control listening on \(port); NDI \(String(cString: pa_ndi_version()))")
        finder = pa_ndi_finder_create()
        displayCallback = { _, _, user in
            guard let user else { return }
            let engine = Unmanaged<Engine>.fromOpaque(user).takeUnretainedValue()
            DispatchQueue.main.async { engine.displaysChanged() }
        }
        if let displayCallback {
            CGDisplayRegisterReconfigurationCallback(displayCallback, Unmanaged.passUnretained(self).toOpaque())
        }
        scheduleTimers()
        installSessionObservers()
        stage.followDisplays()
        bootstrapOperator()
        publishSnapshot()
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let probes = VendorDriverProbe.all()
            DispatchQueue.main.async { self?.plugins = probes }
        }
    }

    func shutdown() {
        guard !shuttingDown else { return }
        shuttingDown = true
        advertiser.stop()
        timers.forEach { $0.invalidate() }
        camera.stop()
        stage.close()
        if let displayCallback {
            CGDisplayRemoveReconfigurationCallback(displayCallback, Unmanaged.passUnretained(self).toOpaque())
        }
        windows.closeAll()
        compositor.stop()
        server.stop()
        power.stop()
        audio.stop(fadeOut: 0.05)
        for slot in senders.values {
            pa_sender_bridge_request_shutdown(slot.bridge)
            slot.process.stop()
            pa_sender_bridge_close(slot.bridge)
        }
        if let receiver {
            pa_recv_bridge_request_shutdown(receiver.bridge)
            receiver.process.stop()
            pa_recv_bridge_close(receiver.bridge)
        }
        if let finder { pa_ndi_finder_destroy(finder) }
        log.write("shutdown")
        persistLiveState(cleanShutdown: true)
        NSApp.terminate(nil)
    }

    func next() {
        guard !plan.slides.isEmpty else { return }
        takeSlide { $0.advance() }
    }

    func previous() {
        guard !plan.slides.isEmpty else { return }
        takeSlide { $0.back() }
    }

    func go(to index: Int) {
        guard plan.slides.indices.contains(index) else { return }
        takeSlide { $0.go(to: index) }
    }

    /// Moves live to another slide, then fires that slide's macros once.
    private func takeSlide(_ body: (inout OperatorSession) -> Void) {
        let before = liveIndex
        let wasCleared = cleared.contains(.slide)
        mutate(slideChanged: true, body)
        if liveIndex != before || wasCleared { fireLiveSlideMacros() }
    }

    func clearWords() {
        mutate(slideChanged: true) { $0.clearWords() }
    }

    func clearBackground() {
        mutate(slideChanged: false) { $0.clearBackground() }
    }

    func mutate(slideChanged: Bool, _ body: (inout OperatorSession) -> Void) {
        var session = OperatorSession(plan: plan, liveIndex: liveIndex, cleared: cleared, showingLogo: showingLogo)
        body(&session)
        liveIndex = session.liveIndex
        previewIndex = session.previewIndex
        cleared = session.cleared
        let wasLogo = showingLogo
        showingLogo = session.showingLogo
        if showingLogo {
            overlay = plan.organizationName.isEmpty ? "Logo" : plan.organizationName
            cleared.remove(.overlay)
        } else if wasLogo {
            overlay = ""
        }
        if slideChanged { applySlideSideEffects() }
        publishSnapshot()
        broadcast()
    }

    func setLinesPerSlide(_ value: Int) {
        if sundayLock { statusLine = "Sunday lock is on. Line count stays as it is."; return }
        let next = max(1, min(4, value))
        guard next != appliedLinesPerSlide else {
            linesPerSlide = next
            return
        }
        appliedLinesPerSlide = next
        linesPerSlide = next
        let currentTitle = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].itemTitle : nil
        let currentSection = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex].sectionLabel : nil
        if plan.id == SamplePlan.id || plan.id.isEmpty {
            plan = SamplePlan.make(linesPerSlide: next)
        } else {
            plan.slides = PlanReflow.apply(plan.slides, perSlide: next)
        }
        if let currentTitle, let index = plan.slides.firstIndex(where: { $0.itemTitle == currentTitle && $0.sectionLabel == currentSection }) {
            liveIndex = index
        } else if let currentTitle, let index = plan.slides.firstIndex(where: { $0.itemTitle == currentTitle }) {
            liveIndex = index
        } else {
            liveIndex = min(liveIndex, max(0, plan.slides.count - 1))
        }
        previewIndex = min(liveIndex + 1, max(0, plan.slides.count - 1))
        applySlideSideEffects()
        publishSnapshot()
    }

    func loadDemoService() throws {
        let files = try DemoMedia.write(into: library.mediaDirectory)
        plan = ServiceDemo.make(imagePath: files.image.path, videoPath: files.video.path, linesPerSlide: linesPerSlide)
        liveIndex = 0
        previewIndex = min(1, max(0, plan.slides.count - 1))
        announcement = "Visitors are welcome."
        cleared.remove(.announcements)
        cleared.remove(.slide)
        cleared.remove(.lowerThird)
        applySlideSideEffects()
        publishSnapshot()
        statusLine = "Loaded the sample service."
        broadcast()
    }

    private func applySlideSideEffects() {
        guard let slide = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex] : nil else {
            media.stop()
            return
        }
        if slide.itemType == .announcement {
            announcement = slide.lines.joined(separator: " ")
            cleared.remove(.announcements)
        }
        if let path = slide.imagePath, MediaKind.isVideo(path), !cleared.contains(.slide) {
            media.play(path: path)
        } else {
            media.stop()
        }
    }

    func clear(_ layer: LayerKind) {
        cleared.insert(layer)
        if layer == .overlay { showingLogo = false }
        if layer == .audio { audio.stop(fadeOut: 0.4) }
        if layer == .slide { media.stop() }
        if layer == .mask { maskEnabled = false }
        publishSnapshot()
        broadcast()
    }

    func clearAll() {
        maskEnabled = false
        mutate(slideChanged: true) { $0.clearAll() }
        audio.stop(fadeOut: 0.35)
    }

    func clearToLogo() {
        media.stop()
        let state = mediaLibrary.setLogoVisible(true, notify: false)
        showLogoState(state)
    }

    func blackout() {
        clearAll()
        cleared.remove(.screenColor)
        styles.screenColor = .black
        publishSnapshot()
    }

    func apply(preset named: String, to outputID: UUID) throws {
        guard let preset = presets.first(where: { $0.name.caseInsensitiveCompare(named) == .orderedSame || $0.id.uuidString == named }) else {
            throw PluginError.unavailable("No output preset named \(named)")
        }
        guard let index = outputs.firstIndex(where: { $0.id == outputID }) else { return }
        outputs[index].presetID = preset.id
        outputs[index].presetName = preset.name
        outputs[index].layers = preset.visualLayers()
        if preset.name == "Lower third" {
            outputs[index].includeAlpha = true
        }
        saveConfig()
        publishSnapshot()
    }

    func hx3Decision() -> HX3Gate.Decision {
        HX3Gate.decide(sdkAvailable: pa_ndi_hx3_encode_available() != 0, status: hx3Status)
    }

    func addOutput(name: String, kind: OutputKind, width: Int, height: Int, fps: FrameRate, alpha: Bool, alphaMode: AlphaMode, sourceName: String, groups: String, displayUUID: String?, presetName: String, timingMark: Bool) throws -> OutputDescriptor {
        try refuseIfSundayLocked()
        if kind == .ndiHX3 {
            switch HX3Gate.decide(sdkAvailable: pa_ndi_hx3_encode_available() != 0, status: hx3Status) {
            case .use:
                break
            case .fallback(let message):
                throw PluginError.unavailable(message)
            }
        }
        if kind == .decklink || kind == .aja {
            let probe = kind == .decklink ? VendorDriverProbe.deckLink() : VendorDriverProbe.aja()
            throw PluginError.unavailable(probe.note)
        }
        let preset = presets.first { $0.name.caseInsensitiveCompare(presetName) == .orderedSame } ?? presets[0]
        let output = OutputDescriptor(
            id: UUID(),
            name: name,
            kind: kind,
            width: width,
            height: height,
            frameRate: fps,
            includeAlpha: alpha,
            alphaMode: alphaMode,
            ndiSourceName: sourceName.isEmpty ? name : sourceName,
            ndiGroups: groups,
            displayUUID: displayUUID,
            presetID: preset.id,
            presetName: preset.name,
            layers: preset.visualLayers(),
            enabled: true,
            timingMark: timingMark
        )
        outputs.append(output)
        if kind == .ndiFull { try startSender(output) }
        saveConfig()
        publishSnapshot()
        return output
    }

    func removeOutput(_ id: UUID) {
        if let slot = senders.removeValue(forKey: id) {
            pa_sender_bridge_request_shutdown(slot.bridge)
            slot.process.stop()
            pa_sender_bridge_close(slot.bridge)
        }
        compositor.forgetOutput(id)
        outputs.removeAll { $0.id == id }
        saveConfig()
        publishSnapshot()
    }

    /// 100 is the full NDI stream. 0 is the low-bandwidth proxy.
    private(set) var inputBandwidth: Int32 = 100

    func setInputBandwidth(_ bandwidth: Int32) {
        inputBandwidth = bandwidth == 0 ? 0 : 100
        pa_recv_bridge_set_bandwidth(receiver?.bridge, inputBandwidth)
        statusLine = inputBandwidth == 0 ? "Live input is the low-bandwidth proxy." : "Live input is full bandwidth."
    }

    func selectInput(kind: InputKind, name: String, url: String, deviceID: String) {
        autoLoopback = false
        input = LiveInputSelection(kind: kind, name: name, url: url, deviceID: deviceID)
        if kind != .avFoundation {
            camera.stop()
            compositor.attachCamera(nil)
        }
        if kind == .ndi {
            pa_recv_bridge_set_source(receiver?.bridge, name, url)
            pa_recv_bridge_set_bandwidth(receiver?.bridge, inputBandwidth)
            cleared.remove(.liveInput)
        } else if kind == .avFoundation {
            pa_recv_bridge_set_source(receiver?.bridge, "", "")
            statusLine = "Opening \(name.isEmpty ? "the camera" : name)."
            let wanted = deviceID
            let open = { [weak self] in
                DispatchQueue.global(qos: .userInitiated).async {
                    do {
                        try self?.camera.start(deviceID: wanted)
                        DispatchQueue.main.async {
                            guard let self, self.input.kind == .avFoundation else { return }
                            self.compositor.attachCamera(self.camera)
                            self.cleared.remove(.liveInput)
                            self.statusLine = "Camera is live on the input layer."
                            self.log.write("camera live \(self.input.name)")
                            self.publishSnapshot()
                        }
                    } catch {
                        DispatchQueue.main.async {
                            self?.statusLine = error.localizedDescription
                            self?.log.write("camera: \(error.localizedDescription)")
                        }
                    }
                }
            }
            if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
                AVCaptureDevice.requestAccess(for: .video) { granted in
                    DispatchQueue.main.async {
                        if granted { open() }
                        else {
                            self.statusLine = "Camera permission is off. System Settings → Privacy & Security → Camera."
                            self.log.write("camera: permission denied")
                        }
                    }
                }
            } else {
                open()
            }
        } else if kind == .none {
            pa_recv_bridge_set_source(receiver?.bridge, "", "")
            cleared.insert(.liveInput)
        } else {
            cleared.remove(.liveInput)
        }
        publishSnapshot()
    }

    func setTransition(_ layer: LayerKind, hook: TransitionHook) {
        transitions[layer] = hook.clamped()
        publishSnapshot()
    }

    /// Called when the operator opens the system AirPlay menu: the next new screen that joins gets the audience output.
    func beginAirPlayWatch() {
        airPlayWaitingDisplays = Set(DisplayCatalog.current().map(\.id))
    }

    /// Puts the audience output full screen on a Mac screen, usually an AirPlay screen. NDI outputs are left alone.
    func attachAirPlay(displayID: String) {
        guard let display = DisplayCatalog.current().first(where: { $0.id == displayID }) else {
            statusLine = "That screen is not connected."
            return
        }
        if let index = outputs.firstIndex(where: { $0.kind == .airPlay }) {
            outputs[index].displayUUID = display.id
            outputs[index].enabled = true
            outputs[index].name = "AirPlay: \(display.name)"
        } else {
            var output = make("AirPlay: \(display.name)", .airPlay, presets[0], alpha: false, mark: false, source: "AirPlay")
            output.displayUUID = display.id
            outputs.append(output)
        }
        airPlayWaitingDisplays = nil
        saveConfig()
        displays = DisplayCatalog.current()
        windows.sync(outputs: outputs, displays: displays, surface: { self.compositor.previewSurface(id: $0) })
        publishSnapshot()
        statusLine = "Audience output is on \(display.name)."
    }

    func displaysChanged() {
        let online = DisplayCatalog.current().filter { !simulatedOfflineDisplays.contains($0.id) }
        if let before = airPlayWaitingDisplays, let joined = AirPlayAttach.newScreen(before: before, now: online.map(\.fact)) {
            attachAirPlay(displayID: joined.id)
        }
        let missing = outputs.filter { output in
            guard output.kind == .physicalDisplay, let uuid = output.displayUUID, !uuid.isEmpty else { return false }
            return !online.contains { $0.id == uuid }
        }
        displays = online
        if !missing.isEmpty {
            log.write("display unplugged: \(missing.map(\.name).joined(separator: ", ")). The output is kept and will come back with the display.")
            statusLine = "A display was unplugged. Its output is waiting for it."
        }
        stage.followDisplays()
        windows.sync(outputs: outputs, displays: displays, surface: { self.compositor.previewSurface(id: $0) })
        publishSnapshot()
    }

    private func scheduleTimers() {
        let stats = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            self?.refreshStats()
        }
        let watch = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.watchProcesses()
        }
        let find = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.pollSources()
        }
        timers = [stats, watch, find]
    }

    private func refreshStats() {
        var snapshot = compositor.currentStats()
        for (id, slot) in senders {
            var timing = snapshot.outputs[id] ?? OutputTiming()
            timing.restarts = slot.process.restarts
            snapshot.outputs[id] = timing
            restarts[id] = slot.process.restarts
        }
        stats = snapshot
        let cpu = SystemLoad.sample()
        processCPU = cpu.process
        systemCPU = cpu.system
        audioPlaying = audio.playing
        frameToken &+= 1
        noteNetworkPermission()
        if frameToken % 4 == 0 { refreshChecklist() }
        windows.sync(outputs: outputs, displays: displays, surface: { self.compositor.previewSurface(id: $0) })
        stage.followDisplays()
        refreshStage()
        tickAutoAdvance()
        multitrack.poll()
        transport = multitrack.snapshot
        if let section = multitrack.takePendingSection() {
            followMultitrackSection(section)
        }
        if frameToken % 20 == 0 {
            let pieces = outputs.map { output -> String in
                let timing = snapshot.outputs[output.id]
                return "\(output.name) presented=\(timing?.presented ?? 0) drops=\(timing?.dropped ?? 0) sender=\(timing?.senderFrames ?? 0) restarts=\(timing?.restarts ?? 0) connections=\(timing?.connections ?? 0) interval=\(String(format: "%.2f", timing?.lastIntervalMilliseconds ?? 0))ms"
            }
            log.write("fps=\(String(format: "%.2f", snapshot.fps)) gpu=\(String(format: "%.2f", snapshot.gpuMilliseconds))ms cpu=\(String(format: "%.1f", processCPU))% inputFrames=\(snapshot.inputFrames) inputDrops=\(snapshot.inputDrops) inputLatency=\(String(format: "%.2f", snapshot.inputLatencyMilliseconds))ms | \(pieces.joined(separator: " | "))")
        }
    }

    private func watchProcesses() {
        let now = nowNanoseconds()
        for slot in senders.values {
            pa_sender_bridge_owner_pulse(slot.bridge)
            if let reason = slot.process.shouldRestart(heartbeatNanoseconds: pa_sender_bridge_heartbeat_ns(slot.bridge), nowNanoseconds: now) {
                slot.process.restart(reason: reason) { pa_sender_bridge_reset_slots(slot.bridge) }
                log.write("sender \(slot.process.label) \(reason) restarts=\(slot.process.restarts)")
            }
        }
        if let receiver {
            pa_recv_bridge_owner_pulse(receiver.bridge)
            if let reason = receiver.process.shouldRestart(heartbeatNanoseconds: pa_recv_bridge_heartbeat_ns(receiver.bridge), nowNanoseconds: now) {
                receiver.process.restart(reason: reason) { pa_recv_bridge_reset_slots(receiver.bridge) }
                log.write("receiver \(reason) restarts=\(receiver.process.restarts)")
            }
        }
    }

    private func pollSources() {
        guard let finder else { return }
        DispatchQueue.global(qos: .utility).async { [weak self] in
            var buffer = [PASourceInfo](repeating: PASourceInfo(), count: 64)
            let count = buffer.withUnsafeMutableBufferPointer { raw -> Int32 in
                pa_ndi_finder_poll(finder, raw.baseAddress, 64, 50)
            }
            let found = Array(buffer.prefix(Int(count)))
            DispatchQueue.main.async {
                guard let self else { return }
                self.sources = found
                if self.autoLoopback, self.input.kind != .ndi, let match = found.first(where: { cString( $0.name).contains("(Main)") }) {
                    let name = cString( match.name)
                    let url = cString( match.url)
                    self.input = LiveInputSelection(kind: .ndi, name: name, url: url, deviceID: "")
                    self.cleared.remove(.liveInput)
                    pa_recv_bridge_set_source(self.receiver?.bridge, name, url)
                    self.publishSnapshot()
                    self.log.write("live input loopback \(name)")
                }
            }
        }
    }

    func publishSnapshot() {
        let slide = plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex] : nil
        var renderOutputs: [RenderOutput] = []
        for output in outputs {
            renderOutputs.append(RenderOutput(
                id: output.id,
                name: output.name,
                kind: output.kind,
                width: output.width,
                height: output.height,
                fps: output.frameRate.fps,
                includeAlpha: output.includeAlpha,
                alphaMode: output.alphaMode,
                layers: output.layers,
                enabled: output.enabled,
                timingMark: output.timingMark,
                sender: senders[output.id]?.bridge
            ))
        }
        let placement = logoPlacement
        let mediaItem = liveMediaItem()
        let foreground = MediaBehavior.coversText(mediaItem, backgroundCleared: cleared.contains(.background))
        compositor.setSnapshot(RenderSnapshot(
            outputs: renderOutputs,
            slideLines: slide?.lines ?? [],
            slideImagePath: slide?.imagePath,
            slideReference: slide?.reference,
            slideType: slide?.itemType ?? .song,
            slideCleared: cleared.contains(.slide) || foreground,
            lowerCleared: cleared.contains(.lowerThird) || foreground,
            announcement: announcement,
            announcementCleared: cleared.contains(.announcements) || announcement.isEmpty,
            overlay: overlay,
            overlayCleared: cleared.contains(.overlay) || overlay.isEmpty,
            message: message,
            messageCleared: cleared.contains(.messages) || message.isEmpty,
            maskEnabled: maskEnabled && !cleared.contains(.mask),
            maskInset: maskInset,
            screen: styles.screenColor,
            background: styles.backgroundColor,
            screenCleared: cleared.contains(.screenColor) || cleared.contains(.background),
            backgroundCleared: cleared.contains(.background),
            backgroundMediaPath: liveBackgroundPath(),
            motion: nil,
            logoImagePath: showingLogo ? catalog.logoPath : nil,
            logoX: placement.x,
            logoY: placement.y,
            logoScale: placement.scale,
            logoOpacity: placement.opacity,
            backgroundScale: mediaItem?.settings.scale.rawValue ?? "fill",
            backgroundLoop: mediaItem?.settings.loop ?? true,
            backgroundTrimStart: mediaItem?.settings.trimStart ?? 0,
            backgroundTrimEnd: mediaItem?.settings.trimEnd ?? 0,
            backgroundPosition: mediaItem?.settings.position ?? 0,
            backgroundTransport: mediaItem?.settings.transport.rawValue ?? "playing",
            backgroundStill: mediaItem.map { $0.kind != .video || $0.settings.background == .still } ?? false,
            liveCleared: cleared.contains(.liveInput) || input.kind == .none,
            transitions: transitions,
            styles: styles,
            frame: 0,
            receiver: receiver?.bridge
        ))
        if operatorReady { persistLiveState(cleanShutdown: false) }
    }

    func broadcast() {
        server.broadcast(apiLive())
    }

    private func startSender(_ output: OutputDescriptor) throws {
        guard let executable = HelperLocator.url(named: "ndi-sender") else {
            throw PluginError.unavailable("ndi-sender helper was not built next to the app")
        }
        let shm = "/pa-s-\(output.id.uuidString.prefix(8))"
        let fourcc: UInt32 = output.includeAlpha ? fourcc("UYVA") : fourcc("UYVY")
        let stride = UInt32(output.width * 2)
        var bytes = stride * UInt32(output.height)
        if output.includeAlpha { bytes += UInt32(output.width * output.height) }
        let bridge = pa_sender_bridge_open(shm, UInt32(output.width), UInt32(output.height), stride, fourcc, UInt32(output.frameRate.numerator), UInt32(max(1, output.frameRate.denominator)), bytes, output.ndiSourceName, output.ndiGroups)
        guard let bridge else {
            throw PluginError.unavailable(String(cString: pa_ndi_last_error()))
        }
        let process = IsolatedNDIProcess(label: output.ndiSourceName, executable: executable, arguments: [String(cString: pa_sender_bridge_shm_name(bridge))])
        process.onLog = { [weak self] line in self?.log.write("sender \(output.ndiSourceName): \(line)") }
        process.start()
        senders[output.id] = SenderSlot(bridge: bridge, process: process)
    }

    private func startReceiver() throws {
        guard let executable = HelperLocator.url(named: "ndi-receiver") else {
            throw PluginError.unavailable("ndi-receiver helper was not built next to the app")
        }
        let capacity = UInt32(3840 * 2160 * 4)
        let bridge = pa_recv_bridge_open("/pa-r-liveinput", capacity)
        guard let bridge else { throw PluginError.unavailable(String(cString: pa_ndi_last_error())) }
        let process = IsolatedNDIProcess(label: "live-input", executable: executable, arguments: [String(cString: pa_recv_bridge_shm_name(bridge))])
        process.onLog = { [weak self] line in self?.log.write("receiver: \(line)") }
        process.start()
        receiver = ReceiverSlot(bridge: bridge, process: process)
    }

    private func loadOrCreateOutputs() {
        let url = home.appendingPathComponent("config/runtime.json")
        if let data = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode(SavedRuntime.self, from: data), !saved.outputs.isEmpty {
            outputs = saved.outputs
            if !saved.presets.isEmpty { presets = PresetLibrary.builtIns() + saved.presets.filter { !$0.builtIn } }
            input = saved.input
            autoLoopback = saved.input.kind == .none
            ensureStageOutput()
            return
        }
        let audience = presets[0]
        let lower = presets[1]
        let full = presets[2]
        outputs = [
            make("Main", .ndiFull, audience, alpha: false, mark: true, source: "Main"),
            make("Lower third", .ndiFull, lower, alpha: true, mark: false, source: "Lower third"),
            make("Virtual", .virtualOutput, full, alpha: true, mark: false, source: "Virtual"),
        ]
        ensureStageOutput()
    }

    private func ensureStageOutput() {
        guard !outputs.contains(where: { $0.ndiSourceName == StagePlacement.ndiName || $0.name == StagePlacement.ndiName }) else { return }
        let preset = presets.first ?? PresetLibrary.builtIns()[0]
        outputs.append(make(StagePlacement.ndiName, .ndiFull, preset, alpha: false, mark: false, source: StagePlacement.ndiName))
    }

    private func make(_ name: String, _ kind: OutputKind, _ preset: OutputPreset, alpha: Bool, mark: Bool, source: String) -> OutputDescriptor {
        OutputDescriptor(
            id: UUID(),
            name: name,
            kind: kind,
            width: 1920,
            height: 1080,
            frameRate: .p60,
            includeAlpha: alpha,
            alphaMode: .straight,
            ndiSourceName: source,
            ndiGroups: "",
            displayUUID: nil,
            presetID: preset.id,
            presetName: preset.name,
            layers: preset.visualLayers(),
            enabled: true,
            timingMark: mark
        )
    }

    func saveConfig() {
        let saved = SavedRuntime(outputs: outputs, presets: presets.filter { !$0.builtIn }, input: input)
        let url = home.appendingPathComponent("config/runtime.json")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: url)
        }
    }

    private func runFile(_ name: String) -> URL {
        let directory = home.appendingPathComponent("run")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent(name)
    }

    private func nowNanoseconds() -> UInt64 {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return mach_absolute_time() * UInt64(info.numer) / UInt64(info.denom)
    }

    func onMain<T>(_ work: () throws -> T) rethrows -> T {
        if Thread.isMainThread { return try work() }
        return try DispatchQueue.main.sync(execute: work)
    }

    private func inputFormat() -> (width: UInt32, height: UInt32, fourcc: String) {
        var width: UInt32 = 0
        var height: UInt32 = 0
        var code: UInt32 = 0
        if let bridge = receiver?.bridge {
            pa_recv_bridge_format(bridge, &width, &height, &code)
        }
        let bytes = [UInt8(code & 255), UInt8((code >> 8) & 255), UInt8((code >> 16) & 255), UInt8((code >> 24) & 255)]
        let text = String(bytes: bytes.filter { $0 >= 32 && $0 < 127 }, encoding: .ascii) ?? ""
        return (width, height, text)
    }

    func apiStatus() -> [String: Any] {
        onMain {
            var outputStats: [[String: Any]] = []
            for output in self.outputs {
                let timing = self.stats.outputs[output.id]
                outputStats.append([
                    "id": output.id.uuidString,
                    "name": output.name,
                    "kind": output.kind.rawValue,
                    "fps": output.frameRate.fps,
                    "presented": timing?.presented ?? 0,
                    "dropped": timing?.dropped ?? 0,
                    "gpuMilliseconds": timing?.gpuMilliseconds ?? self.stats.gpuMilliseconds,
                    "intervalMilliseconds": timing?.lastIntervalMilliseconds ?? 0,
                    "senderFrames": timing?.senderFrames ?? 0,
                    "senderDrops": timing?.senderDrops ?? 0,
                    "connections": timing?.connections ?? 0,
                    "restarts": timing?.restarts ?? 0,
                    "alpha": output.includeAlpha,
                    "alphaMode": output.alphaMode.rawValue,
                ])
            }
            return [
                "organization": self.plan.organizationName,
                "service": self.plan.title,
                "fps": self.stats.fps,
                "gpuMilliseconds": self.stats.gpuMilliseconds,
                "processCPU": self.processCPU,
                "systemCPU": self.systemCPU,
                "hx3": self.hx3Status,
                "port": self.controlPort,
                "input": [
                    "kind": self.input.kind.rawValue,
                    "name": self.input.name,
                    "url": self.input.url,
                    "bandwidth": self.inputBandwidth == 0 ? "lowest" : "highest",
                    "width": self.inputFormat().width,
                    "height": self.inputFormat().height,
                    "fourcc": self.inputFormat().fourcc,
                    "frames": self.stats.inputFrames,
                    "dropped": self.stats.inputDrops,
                    "latencyMilliseconds": self.stats.inputLatencyMilliseconds,
                    "maxLatencyMilliseconds": self.stats.inputMaxLatencyMilliseconds,
                    "connected": self.stats.inputConnected,
                    "zeroCopy": self.stats.inputZeroCopy,
                ],
                "audioPlaying": self.audioPlaying,
                "status": self.statusLine,
                "sleepHeld": self.power.isHolding,
                "screenLocked": self.screenLocked,
                "stageMessage": self.stageMessage,
                "timers": self.timerJSON(),
                "outputs": outputStats,
            ]
        }
    }

    func apiLive() -> [String: Any] {
        onMain {
            let slide = self.plan.slides.indices.contains(self.liveIndex) ? self.plan.slides[self.liveIndex] : nil
            let preview = self.plan.slides.indices.contains(self.previewIndex) ? self.plan.slides[self.previewIndex] : nil
            return [
                "liveIndex": self.liveIndex,
                "previewIndex": self.previewIndex,
                "slideCount": self.plan.slides.count,
                "counter": SlideCounter.text(index: self.liveIndex, count: self.plan.slides.count),
                "service": self.plan.title,
                "live": self.slideJSON(slide),
                "preview": self.slideJSON(preview),
                "announcement": self.announcement,
                "overlay": self.overlay,
                "logo": self.showingLogo,
                "itemIndex": slide?.itemIndex ?? -1,
                "cleared": self.cleared.map(\.rawValue).sorted(),
                "layers": LayerKind.stackOrder.map(\.rawValue) + [LayerKind.audio.rawValue],
            ]
        }
    }

    func apiNext() { onMain { self.next() } }
    func apiPrevious() { onMain { self.previous() } }
    func apiGo(slide: Int) { onMain { self.go(to: slide) } }
    func apiClearLayer(_ name: String) { onMain { if let layer = LayerKind(apiName: name) { self.clear(layer) } } }
    func apiClearAll() { onMain { self.clearAll() } }
    func apiClearToLogo() { onMain { self.clearToLogo() } }
    func apiLoadDemoService() throws { try onMain { try self.loadDemoService() } }
    func apiOutputs() -> [[String: Any]] { onMain { self.outputs.map(self.outputJSON) } }
    func apiAddOutput(_ body: [String: Any]) throws -> [String: Any] {
        try onMain {
            let kind = OutputKind(rawValue: body["kind"] as? String ?? "ndiFull") ?? .ndiFull
            let fps = FrameRate(numerator: body["numerator"] as? Int ?? 60, denominator: body["denominator"] as? Int ?? 1)
            let output = try self.addOutput(
                name: body["name"] as? String ?? "Output",
                kind: kind,
                width: body["width"] as? Int ?? 1920,
                height: body["height"] as? Int ?? 1080,
                fps: fps,
                alpha: body["includeAlpha"] as? Bool ?? false,
                alphaMode: AlphaMode(rawValue: body["alphaMode"] as? String ?? "straight") ?? .straight,
                sourceName: body["ndiSourceName"] as? String ?? "",
                groups: body["ndiGroups"] as? String ?? "",
                displayUUID: body["displayUUID"] as? String,
                presetName: body["preset"] as? String ?? "Audience",
                timingMark: body["timingMark"] as? Bool ?? false
            )
            return self.outputJSON(output)
        }
    }
    func apiRemoveOutput(_ id: UUID) { onMain { self.removeOutput(id) } }
    func apiApplyPreset(output: UUID, name: String) throws { try onMain { try self.apply(preset: name, to: output) } }
    func apiPresets() -> [[String: Any]] {
        onMain { self.presets.map { ["id": $0.id.uuidString, "name": $0.name, "layers": $0.layers.map(\.rawValue), "builtIn": $0.builtIn] } }
    }
    func apiSetTransition(layer: String, kind: String, duration: Double) {
        onMain {
            guard let layer = LayerKind(apiName: layer) else { return }
            self.setTransition(layer, hook: TransitionHook(kind: TransitionKind(apiValue: kind), duration: duration))
        }
    }
    func apiSources() -> [[String: Any]] {
        onMain { self.sources.map { ["name": cString( $0.name), "url": cString( $0.url)] } }
    }
    func apiSetLiveInput(_ body: [String: Any]) throws {
        onMain {
            if let bandwidth = body["bandwidth"] as? String {
                self.setInputBandwidth(InputBandwidth(apiValue: bandwidth).ndiValue)
            }
            let kind = InputKind(rawValue: body["kind"] as? String ?? "ndi") ?? .ndi
            let name = body["name"] as? String ?? ""
            var url = body["url"] as? String ?? ""
            if url.isEmpty, let address = body["address"] as? String, !address.isEmpty {
                url = address
            }
            if kind == .ndi, name.isEmpty, !url.isEmpty {
                self.selectInput(kind: .ndi, name: url, url: url, deviceID: "")
            } else if body["name"] != nil || body["url"] != nil || body["address"] != nil || body["kind"] != nil {
                self.selectInput(kind: kind, name: name.isEmpty ? url : name, url: url, deviceID: body["deviceID"] as? String ?? "")
            }
        }
    }
    func apiAudioPlay(fadeIn: Double, bed: Bool) { onMain { self.audio.play(bedLoop: bed, fadeIn: fadeIn); self.audioPlaying = true; self.cleared.remove(.audio) } }
    func apiAudioStop(fadeOut: Double) { onMain { self.clear(.audio); self.audio.stop(fadeOut: fadeOut) } }
    func apiAudioDevices() -> [[String: Any]] { onMain { self.audioDevices.map { ["id": $0.id, "name": $0.name] } } }
    func apiSetAudioDevice(_ id: UInt32) { onMain { self.audio.select(device: AudioDeviceID(id)); self.audioDeviceName = self.audio.deviceName } }
    func apiSetText(layer: String, text: String) {
        onMain {
            switch layer {
            case "announcements": self.announcement = text; self.cleared.remove(.announcements)
            case "overlay": self.overlay = text; self.cleared.remove(.overlay)
            case "messages": self.message = text; self.cleared.remove(.messages)
            default: break
            }
            self.publishSnapshot()
        }
    }
    func apiSetMask(enabled: Bool, inset: Double) { onMain { self.maskEnabled = enabled; self.maskInset = inset; if enabled { self.cleared.remove(.mask) }; self.publishSnapshot() } }
    func apiSetColor(layer: String, color: RGBAColor) {
        onMain {
            if layer == "screenColor" { self.styles.screenColor = color; self.cleared.remove(.screenColor) }
            if layer == "background" { self.styles.backgroundColor = color; self.cleared.remove(.background) }
            self.publishSnapshot()
        }
    }
    func apiFireCue(_ id: String) throws {
        try onMain {
            switch id {
            case "clear-all": self.clearAll()
            case "clear-lyrics": self.clearWords()
            case "clear-lower-third": self.clear(.lowerThird)
            case "blackout": self.blackout()
            case "clear-to-logo": self.clearToLogo()
            default: throw PluginError.unavailable("No cue \(id)")
            }
        }
    }
    func apiPlugins() -> [[String: Any]] {
        onMain {
            var rows: [[String: Any]] = [
                ["id": "ndi", "name": "NDI full bandwidth", "available": true, "note": String(cString: pa_ndi_version())],
                ["id": "ndi-hx3", "name": "NDI HX3", "available": pa_ndi_hx3_encode_available() != 0, "note": self.hx3Status],
            ]
            for plugin in self.plugins {
                rows.append(["id": plugin.identifier, "name": plugin.displayName, "available": plugin.available, "note": plugin.note, "devices": plugin.devices.map { ["id": $0.id, "name": $0.name, "available": $0.available, "note": $0.note] }])
            }
            rows.append(["id": "displays", "name": "macOS displays", "available": true, "devices": self.displays.map { ["id": $0.id, "name": $0.name, "width": $0.width, "height": $0.height] }])
            return rows
        }
    }
    func apiShutdown() { DispatchQueue.main.async { self.shutdown() } }

    private func slideJSON(_ slide: PlanSlide?) -> [String: Any] {
        guard let slide else { return [:] }
        return [
            "id": slide.id.uuidString,
            "title": slide.itemTitle,
            "item": slide.itemIndex,
            "type": slide.itemType.rawValue,
            "section": slide.sectionLabel,
            "lines": slide.lines,
            "reference": slide.reference ?? "",
            "image": slide.imagePath ?? "",
            "video": slide.imagePath.map { MediaKind.isVideo($0) } ?? false,
        ]
    }

    private func outputJSON(_ output: OutputDescriptor) -> [String: Any] {
        [
            "id": output.id.uuidString,
            "name": output.name,
            "kind": output.kind.rawValue,
            "width": output.width,
            "height": output.height,
            "frameRate": ["numerator": output.frameRate.numerator, "denominator": output.frameRate.denominator],
            "includeAlpha": output.includeAlpha,
            "alphaMode": output.alphaMode.rawValue,
            "ndiSourceName": output.ndiSourceName,
            "ndiGroups": output.ndiGroups,
            "preset": output.presetName,
            "layers": output.layers.map(\.rawValue),
            "enabled": output.enabled,
            "displayUUID": output.displayUUID ?? "",
            "displayAttached": self.displayAttached(output),
        ]
    }
}

private struct SenderSlot {
    var bridge: OpaquePointer
    var process: IsolatedNDIProcess
}

private struct ReceiverSlot {
    var bridge: OpaquePointer
    var process: IsolatedNDIProcess
}

private struct SavedRuntime: Codable {
    var outputs: [OutputDescriptor]
    var presets: [OutputPreset]
    var input: LiveInputSelection
}

func cString<T>(_ value: T) -> String {
    withUnsafePointer(to: value) { pointer in
        pointer.withMemoryRebound(to: CChar.self, capacity: MemoryLayout<T>.size) {
            String(cString: $0)
        }
    }
}

private func fourcc(_ text: String) -> UInt32 {
    let bytes = Array(text.utf8)
    return UInt32(bytes[0]) | (UInt32(bytes[1]) << 8) | (UInt32(bytes[2]) << 16) | (UInt32(bytes[3]) << 24)
}
