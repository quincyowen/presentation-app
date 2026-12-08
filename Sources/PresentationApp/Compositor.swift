import CNDI
import CoreVideo
import Foundation
import IOSurface
import Metal
import PresentationCore
import QuartzCore

final class Compositor {
    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let composite: MTLComputePipelineState
    private let convert: MTLComputePipelineState
    private let upload: MTLComputePipelineState
    private let canonical =  CGSize(width: 1920, height: 1080)
    private var slide: TextPair
    private var lower: TextPair
    private var announcement: TextPair
    private var overlay: TextPair
    private var message: TextPair
    private var liveTexture: MTLTexture
    private var blank: MTLTexture
    private var backgroundTexture: MTLTexture!
    private var backgroundSurface: IOSurface!
    private var backgroundToken = ""
    private var motionRenderer: MotionRenderer?
    private let motionVideo = MotionVideo()
    private var motionVideoActive = false
    private var outputTargets: [UUID: OutputTarget] = [:]
    private var senderBuffers: [UUID: [MTLBuffer?]] = [:]
    private var senderBufferAddresses: [UUID: [UInt]] = [:]
    private let statsLock = NSLock()
    private var statsSnapshot = CompositorStats()
    private var presentedInWindow: UInt64 = 0
    private var windowStarted = CACurrentMediaTime()
    private var inputLatencyMax: Double = 0
    private var zeroCopyLive = false
    private var camera: CameraFeed?
    private var cameraBuffer: MTLBuffer?
    private var cameraFrames: UInt64 = 0
    private var media: MediaFeed?
    private let paceLock = NSLock()
    private var gpuBusy = false
    private var frameCounter: UInt64 = 0
    private var running = false
    private var thread: Thread?
    private let stopped = DispatchSemaphore(value: 0)
    private let snapshotLock = NSLock()
    private var snapshot = RenderSnapshot()
    private var timebase = mach_timebase_info_data_t()

    init() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw CompositorError.device
        }
        self.device = device
        self.queue = queue
        let library = try MetalLibrary.makeLibrary(device: device)
        guard let composite = library.makeFunction(name: "composite"),
              let convert = library.makeFunction(name: "bgra_to_yuv"),
              let upload = library.makeFunction(name: "upload_live") else {
            throw CompositorError.shader("Missing shader function")
        }
        self.composite = try device.makeComputePipelineState(function: composite)
        self.convert = try device.makeComputePipelineState(function: convert)
        self.upload = try device.makeComputePipelineState(function: upload)
        slide = try TextPair(device: device, size: canonical)
        lower = try TextPair(device: device, size: canonical)
        announcement = try TextPair(device: device, size: canonical)
        overlay = try TextPair(device: device, size: canonical)
        message = try TextPair(device: device, size: canonical)
        liveTexture = try Self.texture(device: device, size: canonical).texture
        blank = try Self.texture(device: device, size: canonical).texture
        let background = try Self.texture(device: device, size: canonical)
        backgroundTexture = background.texture
        backgroundSurface = background.surface
        mach_timebase_info(&timebase)
    }

    func attachCamera(_ camera: CameraFeed?) {
        self.camera = camera
    }

    func attachMedia(_ media: MediaFeed) {
        self.media = media
    }

    func setSnapshot(_ snapshot: RenderSnapshot) {
        snapshotLock.lock()
        self.snapshot = snapshot
        snapshotLock.unlock()
    }

    func currentStats() -> CompositorStats {
        statsLock.lock()
        defer { statsLock.unlock() }
        return statsSnapshot
    }

    func backgroundIOSurface() -> IOSurface { backgroundSurface }

    func previewSurface(id: UUID) -> IOSurface? {
        statsLock.lock()
        defer { statsLock.unlock() }
        return outputTargets[id]?.surface
    }

    func start() {
        if running { return }
        running = true
        let thread = Thread { [weak self] in
            self?.loop()
            self?.stopped.signal()
        }
        thread.name = "presentation.compositor"
        thread.qualityOfService = .userInteractive
        thread.start()
        self.thread = thread
    }

    func stop() {
        guard running else { return }
        running = false
        thread?.cancel()
        _ = stopped.wait(timeout: .now() + 1)
    }

    private func loop() {
        let ticks = UInt64(1_000_000_000.0 / 60.0 * Double(timebase.denom) / Double(timebase.numer))
        let slice = max(UInt64(1), ticks / 30)
        while running {
            while running && isGPUBusy() {
                mach_wait_until(mach_absolute_time() + slice)
            }
            let before = receivedInputFrames()
            let started = mach_absolute_time()
            tick()
            let earliest = started + ticks * 9 / 10
            let deadline = started + ticks
            while running && mach_absolute_time() < deadline {
                let now = mach_absolute_time()
                if now >= earliest && !isGPUBusy() && receivedInputFrames() != before { break }
                let wake = min(deadline, now + slice)
                if wake > now { mach_wait_until(wake) }
            }
        }
    }

    private func isGPUBusy() -> Bool {
        paceLock.lock()
        defer { paceLock.unlock() }
        return gpuBusy
    }

    private func setGPUBusy(_ busy: Bool) {
        paceLock.lock()
        gpuBusy = busy
        paceLock.unlock()
    }

    private func receivedInputFrames() -> UInt64 {
        snapshotLock.lock()
        defer { snapshotLock.unlock() }
        guard let receiver = snapshot.receiver, !snapshot.liveCleared else { return 0 }
        return pa_recv_bridge_frames_received(receiver)
    }

    private func tick() {
        snapshotLock.lock()
        let frame = snapshot
        snapshotLock.unlock()
        updateText(frame)
        let drawMotion = prepareMotion(frame)
        if let path = frame.slideImagePath, MediaKind.isVideo(path), !frame.slideCleared {
            _ = media?.blit(into: slide.currentSurface)
        }
        guard let commandBuffer = queue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder() else { return }
        if drawMotion, let motion = frame.motion {
            if motionRenderer == nil { motionRenderer = try? MotionRenderer(device: device) }
            _ = motionRenderer?.encode(encoder: encoder, texture: backgroundTexture, choice: motion, time: CACurrentMediaTime())
        }

        var liveSlot = -1
        var liveBridge: OpaquePointer?
        var usedCamera = false
        var inputFrame: UInt64 = 0
        var inputRecvNS: Int64 = 0
        if let camera, !frame.liveCleared, let shot = camera.copyLatest() {
            if cameraBuffer == nil || cameraBuffer?.length != shot.data.count {
                cameraBuffer = device.makeBuffer(length: shot.data.count, options: .storageModeShared)
            }
            if let buffer = cameraBuffer {
                shot.data.withUnsafeBytes { raw in
                    guard let base = raw.baseAddress else { return }
                    buffer.contents().copyMemory(from: base, byteCount: shot.data.count)
                }
                usedCamera = true
                cameraFrames = camera.frames
                zeroCopyLive = false
                var uniforms = liveUniforms(fourcc: 0x41524742, stride: UInt32(shot.stride), width: UInt32(shot.width), height: UInt32(shot.height))
                encoder.setComputePipelineState(upload)
                encoder.setBuffer(buffer, offset: 0, index: 0)
                encoder.setTexture(liveTexture, index: 0)
                encoder.setBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
                dispatch(encoder, state: upload, width: Int(canonical.width), height: Int(canonical.height))
            }
        }
        if !usedCamera, let receiver = frame.receiver, !frame.liveCleared {
            var number: UInt64 = 0
            var sendNS: Int64 = 0
            var recvNS: Int64 = 0
            var fourcc: UInt32 = 0
            var width: UInt32 = 0
            var height: UInt32 = 0
            var stride: UInt32 = 0
            let slot = pa_recv_bridge_acquire_latest(receiver, &number, &sendNS, &recvNS, &fourcc, &width, &height, &stride)
            if slot >= 0, let pointer = pa_recv_bridge_slot_ptr(receiver, slot) {
                liveSlot = Int(slot)
                liveBridge = receiver
                inputFrame = number
                inputRecvNS = recvNS
                let capacity = Int(pa_recv_bridge_frame_bytes(receiver))
                if let buffer = device.makeBuffer(bytesNoCopy: pointer, length: capacity, options: .storageModeShared, deallocator: nil) {
                    zeroCopyLive = true
                    var uniforms = liveUniforms(fourcc: fourcc, stride: stride, width: width, height: height)
                    encoder.setComputePipelineState(upload)
                    encoder.setBuffer(buffer, offset: 0, index: 0)
                    encoder.setTexture(liveTexture, index: 0)
                    encoder.setBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
                    dispatch(encoder, state: upload, width: Int(canonical.width), height: Int(canonical.height))
                }
                let now = nowNanoseconds()
                if sendNS > 0 {
                    let ms = Double(now - sendNS) / 1_000_000
                    if ms >= 0 && ms < 5_000 {
                        inputLatencyMax = max(inputLatencyMax, ms)
                        statsLock.lock()
                        statsSnapshot.inputLatencyMilliseconds = ms
                        statsSnapshot.inputMaxLatencyMilliseconds = inputLatencyMax
                        statsLock.unlock()
                    }
                }
            }
        }

        frameCounter += 1
        let composedFrame = frameCounter
        var publishes: [(OpaquePointer, Int32, UInt64)] = []
        var timings: [UUID: OutputTiming] = [:]
        let stamp = CACurrentMediaTime()
        for output in frame.outputs where output.enabled && output.kind != .ndiHX3 && output.kind != .decklink && output.kind != .aja {
            let target = target(for: output)
            var uniforms = compositeUniforms(frame: frame, output: output, frameIndex: composedFrame)
            encoder.setComputePipelineState(composite)
            encoder.setTexture(frame.backgroundCleared ? blank : backgroundTexture, index: 0)
            encoder.setTexture(frame.liveCleared ? blank : liveTexture, index: 1)
            encoder.setTexture(slide.current, index: 2)
            encoder.setTexture(slide.previous, index: 3)
            encoder.setTexture(announcement.current, index: 4)
            encoder.setTexture(announcement.previous, index: 5)
            encoder.setTexture(overlay.current, index: 6)
            encoder.setTexture(overlay.previous, index: 7)
            encoder.setTexture(lower.current, index: 8)
            encoder.setTexture(lower.previous, index: 9)
            encoder.setTexture(message.current, index: 10)
            encoder.setTexture(message.previous, index: 11)
            encoder.setTexture(target.texture, index: 12)
            encoder.setBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
            dispatch(encoder, state: composite, width: output.width, height: output.height)

            if output.kind == .ndiFull, let sender = output.sender {
                let slot = pa_sender_bridge_acquire(sender)
                if slot < 0 {
                    noteDrop(output.id)
                } else if let pointer = pa_sender_bridge_slot_ptr(sender, slot) {
                    let capacity = Int(pa_sender_bridge_slot_bytes(sender))
                    let buffer = buffer(for: output.id, slot: Int(slot), pointer: pointer, length: capacity)
                    if let buffer {
                        var convertUniforms = uniforms
                        convertUniforms.stride = UInt32(output.width * 2)
                        convertUniforms.includeAlpha = output.includeAlpha ? 1 : 0
                        convertUniforms.alphaMode = output.alphaMode == .premultiplied ? 1 : 0
                        encoder.setComputePipelineState(convert)
                        encoder.setTexture(target.texture, index: 0)
                        encoder.setBuffer(buffer, offset: 0, index: 0)
                        encoder.setBytes(&convertUniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
                        let pairs = max(1, (output.width + 1) / 2)
                        dispatch(encoder, state: convert, width: pairs, height: output.height)
                        publishes.append((sender, slot, composedFrame))
                    } else {
                        pa_sender_bridge_cancel(sender, slot)
                        noteDrop(output.id)
                    }
                }
            }
            var timing = timings[output.id] ?? OutputTiming()
            timing.presented += 1
            timing.lastIntervalMilliseconds = target.lastStamp == 0 ? 0 : (stamp - target.lastStamp) * 1000
            target.lastStamp = stamp
            if let sender = output.sender {
                timing.senderFrames = pa_sender_bridge_frames_sent(sender)
                timing.senderDrops = pa_sender_bridge_frames_dropped(sender)
                timing.connections = Int(pa_sender_bridge_connections(sender))
            }
            timings[output.id] = timing
        }
        encoder.endEncoding()
        setGPUBusy(true)
        commandBuffer.addCompletedHandler { [weak self] buffer in
            let gpu = (buffer.gpuEndTime - buffer.gpuStartTime) * 1000
            for (sender, slot, number) in publishes {
                let sendNS = self?.nowNanoseconds() ?? 0
                let xml = String(format: "<presentationapp frame=\"%llu\" input_frame=\"%llu\" input_recv_ns=\"%lld\" send_ns=\"%lld\"/>", number, inputFrame, inputRecvNS, sendNS)
                xml.withCString { pa_sender_bridge_publish(sender, slot, number, sendNS, $0) }
            }
            self?.setGPUBusy(false)
            if let liveBridge, liveSlot >= 0 {
                pa_recv_bridge_release(liveBridge, Int32(liveSlot))
            }
            self?.finish(gpu: gpu, timings: timings)
        }
        commandBuffer.commit()
    }

    private func finish(gpu: Double, timings: [UUID: OutputTiming]) {
        statsLock.lock()
        presentedInWindow += 1
        let elapsed = CACurrentMediaTime() - windowStarted
        if elapsed >= 1 {
            statsSnapshot.fps = Double(presentedInWindow) / elapsed
            presentedInWindow = 0
            windowStarted = CACurrentMediaTime()
        }
        statsSnapshot.gpuMilliseconds = gpu
        var merged = statsSnapshot.outputs
        for (id, timing) in timings {
            var value = merged[id] ?? OutputTiming()
            value.presented += 1
            value.lastIntervalMilliseconds = timing.lastIntervalMilliseconds
            value.gpuMilliseconds = gpu
            value.senderFrames = timing.senderFrames
            value.senderDrops = timing.senderDrops
            value.connections = timing.connections
            merged[id] = value
        }
        statsSnapshot.outputs = merged
        if camera != nil {
            statsSnapshot.inputFrames = cameraFrames
            statsSnapshot.inputDrops = 0
            statsSnapshot.inputConnected = cameraFrames > 0
        } else if let receiver = snapshotReceiver() {
            statsSnapshot.inputFrames = pa_recv_bridge_frames_received(receiver)
            statsSnapshot.inputDrops = pa_recv_bridge_frames_dropped(receiver)
            statsSnapshot.inputConnected = pa_recv_bridge_connected(receiver) != 0
        }
        statsSnapshot.inputZeroCopy = zeroCopyLive
        statsLock.unlock()
    }

    private func snapshotReceiver() -> OpaquePointer? {
        snapshotLock.lock()
        defer { snapshotLock.unlock() }
        return snapshot.receiver
    }

    private func noteDrop(_ id: UUID) {
        statsLock.lock()
        var timing = statsSnapshot.outputs[id] ?? OutputTiming()
        timing.dropped += 1
        statsSnapshot.outputs[id] = timing
        statsSnapshot.dropped += 1
        statsLock.unlock()
    }

    /// Generated motion is drawn on the GPU in this frame. A looping video is copied in muted.
    private func prepareMotion(_ frame: RenderSnapshot) -> Bool {
        guard !frame.backgroundCleared, frame.backgroundMediaPath == nil, let motion = frame.motion else {
            if motionVideoActive {
                motionVideo.stop()
                motionVideoActive = false
            }
            refreshBackground(frame)
            return false
        }
        if let path = motion.videoPath, !path.isEmpty {
            motionVideoActive = true
            _ = motionVideo.copyFrame(path: path, into: backgroundSurface)
            return false
        }
        if motionVideoActive {
            motionVideo.stop()
            motionVideoActive = false
        }
        return true
    }

    private func refreshBackground(_ frame: RenderSnapshot) {
        guard !frame.backgroundCleared else {
            backgroundToken = ""
            return
        }
        let video = frame.backgroundMediaPath.map(MediaKind.isVideo) == true
        let slideVideo = frame.slideImagePath.map(MediaKind.isVideo) == true && !frame.slideCleared
        if video, !slideVideo, let path = frame.backgroundMediaPath {
            backgroundToken = ""
            let playing = !frame.backgroundStill && frame.backgroundTransport == "playing"
            media?.apply(
                path: path,
                loop: frame.backgroundLoop,
                trimStart: frame.backgroundTrimStart,
                trimEnd: frame.backgroundTrimEnd,
                position: frame.backgroundPosition,
                playing: playing,
                scale: MediaScale(rawValue: frame.backgroundScale) ?? .fill
            )
            _ = media?.blit(into: backgroundSurface)
            return
        }
        let token = "\(frame.screen.r),\(frame.screen.g),\(frame.screen.b)|\(frame.background.r),\(frame.background.g),\(frame.background.b)|\(frame.backgroundMediaPath ?? "")|\(frame.backgroundScale)"
        guard token != backgroundToken else { return }
        backgroundToken = token
        BackgroundCanvas.draw(surface: backgroundSurface, top: frame.screen, bottom: frame.background, imagePath: frame.backgroundMediaPath, scale: MediaScale(rawValue: frame.backgroundScale) ?? .fill)
    }

    private func updateText(_ frame: RenderSnapshot) {
        let styles = frame.styles
        slide.update(
            token: frame.slideCleared ? "cleared" : "\(frame.slideType.rawValue)|\(frame.slideLines.joined(separator: "\n"))|\(frame.slideReference ?? "")|\(frame.slideImagePath ?? "")",
            lines: frame.slideCleared ? [] : frame.slideLines,
            reference: frame.slideType == .scripture ? frame.slideReference : nil,
            style: styles.slideStyle(for: frame.slideType),
            role: .slide,
            hook: frame.transitions[.slide] ?? .cut,
            imagePath: frame.slideCleared ? nil : frame.slideImagePath
        )
        lower.update(
            token: frame.lowerCleared ? "cleared" : "lt|\(frame.slideType.rawValue)|\(frame.slideLines.joined(separator: "\n"))|\(frame.slideReference ?? "")",
            lines: frame.lowerCleared ? [] : frame.slideLines,
            reference: frame.slideType == .scripture ? frame.slideReference : nil,
            style: styles.lowerThirdStyle(for: frame.slideType),
            role: .lowerThird,
            hook: frame.transitions[.lowerThird] ?? .cut
        )
        announcement.update(
            token: frame.announcementCleared ? "cleared" : frame.announcement,
            lines: frame.announcementCleared ? [] : [frame.announcement],
            reference: nil,
            style: styles.announcement,
            role: .announcement,
            hook: frame.transitions[.announcements] ?? .cut
        )
        overlay.update(
            token: frame.overlayCleared ? "cleared" : "\(frame.overlay)|\(frame.logoImagePath ?? "")|\(frame.logoX)|\(frame.logoY)|\(frame.logoScale)|\(frame.logoOpacity)",
            lines: frame.overlayCleared ? [] : [frame.overlay],
            reference: nil,
            style: styles.overlay,
            role: .overlay,
            hook: frame.transitions[.overlay] ?? .cut,
            imagePath: frame.overlayCleared ? nil : frame.logoImagePath,
            imageX: frame.logoX,
            imageY: frame.logoY,
            imageScale: frame.logoScale,
            imageOpacity: frame.logoOpacity
        )
        message.update(
            token: frame.messageCleared ? "cleared" : frame.message,
            lines: frame.messageCleared ? [] : [frame.message],
            reference: nil,
            style: styles.message,
            role: .message,
            hook: frame.transitions[.messages] ?? .cut
        )
    }

    private func compositeUniforms(frame: RenderSnapshot, output: RenderOutput, frameIndex: UInt64) -> Uniforms {
        var uniforms = Uniforms()
        let layers = output.layers.filter { $0 != .mask && $0 != .audio }
        var kinds: [Int32] = []
        var enabled: [Int32] = []
        var transitions: [Int32] = []
        var mixes: [Float] = []
        for layer in LayerKind.stackOrder where layer != .mask && layer != .audio {
            let on = layers.contains(layer) && !isCleared(layer, frame)
            kinds.append(shaderID(layer))
            enabled.append(on ? 1 : 0)
            let hook = frame.transitions[layer] ?? .cut
            transitions.append(transitionID(hook, layer: layer))
            mixes.append(mixValue(hook, layer: layer))
        }
        store8(&uniforms.kind, kinds)
        store8(&uniforms.enabled, enabled)
        store8(&uniforms.transition, transitions)
        store8f(&uniforms.mix, mixes)
        let screen = frame.screenCleared ? RGBAColor.clear : frame.screen
        let background = frame.backgroundCleared ? RGBAColor.clear : frame.background
        uniforms.screenColor = premultiplied(screen)
        uniforms.backgroundColor = premultiplied(background)
        uniforms.backgroundImage = frame.backgroundCleared ? 0 : 1
        uniforms.showMark = output.timingMark ? 1 : 0
        uniforms.frameIndex = UInt32(truncatingIfNeeded: frameIndex)
        uniforms.width = UInt32(output.width)
        uniforms.height = UInt32(output.height)
        uniforms.maskEnabled = (output.layers.contains(.mask) && frame.maskEnabled) ? 1 : 0
        uniforms.maskInset = Float(frame.maskInset)
        uniforms.alphaMode = output.alphaMode == .premultiplied ? 1 : 0
        uniforms.includeAlpha = output.includeAlpha ? 1 : 0
        return uniforms
    }

    private func liveUniforms(fourcc: UInt32, stride: UInt32, width: UInt32, height: UInt32) -> Uniforms {
        var uniforms = Uniforms()
        uniforms.width = UInt32(canonical.width)
        uniforms.height = UInt32(canonical.height)
        uniforms.liveFourCC = fourcc
        uniforms.liveStride = stride
        uniforms.liveWidth = width
        uniforms.liveHeight = height
        return uniforms
    }

    private func isCleared(_ layer: LayerKind, _ frame: RenderSnapshot) -> Bool {
        switch layer {
        case .screenColor: return frame.screenCleared
        case .background: return frame.backgroundCleared
        case .liveInput: return frame.liveCleared
        case .slide: return frame.slideCleared
        case .announcements: return frame.announcementCleared
        case .overlay: return frame.overlayCleared
        case .lowerThird: return frame.lowerCleared
        case .messages: return frame.messageCleared
        case .mask: return !frame.maskEnabled
        case .audio: return true
        }
    }

    private func shaderID(_ layer: LayerKind) -> Int32 {
        switch layer {
        case .screenColor: return 0
        case .background: return 1
        case .liveInput: return 2
        case .slide: return 3
        case .announcements: return 4
        case .overlay: return 5
        case .lowerThird: return 6
        case .messages: return 7
        case .mask: return 8
        case .audio: return -1
        }
    }

    private func transitionID(_ hook: TransitionHook, layer: LayerKind) -> Int32 {
        let pair = pair(for: layer)
        let active = pair?.kind ?? hook.kind
        switch active {
        case .cut: return 0
        case .dissolve: return 1
        case .wipe: return 2
        }
    }

    private func mixValue(_ hook: TransitionHook, layer: LayerKind) -> Float {
        guard let pair = pair(for: layer) else { return 1 }
        if pair.kind == .cut || pair.duration <= 0 { return 1 }
        let elapsed = CACurrentMediaTime() - pair.started
        return Float(min(1, max(0, elapsed / pair.duration)))
    }

    private func pair(for layer: LayerKind) -> TextPair? {
        switch layer {
        case .slide: return slide
        case .lowerThird: return lower
        case .announcements: return announcement
        case .overlay: return overlay
        case .messages: return message
        default: return nil
        }
    }

    private func target(for output: RenderOutput) -> OutputTarget {
        statsLock.lock()
        if let existing = outputTargets[output.id], existing.texture.width == output.width, existing.texture.height == output.height {
            statsLock.unlock()
            return existing
        }
        statsLock.unlock()
        let made = try? Self.texture(device: device, size: CGSize(width: output.width, height: output.height))
        let target = OutputTarget(texture: made?.texture ?? blank, surface: made?.surface)
        statsLock.lock()
        outputTargets[output.id] = target
        statsLock.unlock()
        return target
    }

    func forgetOutput(_ id: UUID) {
        statsLock.lock()
        outputTargets[id] = nil
        senderBuffers[id] = nil
        senderBufferAddresses[id] = nil
        statsLock.unlock()
    }

    private func buffer(for id: UUID, slot: Int, pointer: UnsafeMutableRawPointer, length: Int) -> MTLBuffer? {
        guard slot >= 0, slot < 3 else { return nil }
        var slots = senderBuffers[id] ?? [nil, nil, nil]
        var addresses = senderBufferAddresses[id] ?? [0, 0, 0]
        let address = UInt(bitPattern: pointer)
        if slots[slot] == nil || addresses[slot] != address {
            slots[slot] = device.makeBuffer(bytesNoCopy: pointer, length: length, options: .storageModeShared, deallocator: nil)
            addresses[slot] = address
            senderBuffers[id] = slots
            senderBufferAddresses[id] = addresses
        }
        return slots[slot]
    }

    private func dispatch(_ encoder: MTLComputeCommandEncoder, state: MTLComputePipelineState, width: Int, height: Int) {
        let w = state.threadExecutionWidth
        let h = max(1, state.maxTotalThreadsPerThreadgroup / w)
        encoder.dispatchThreads(
            MTLSize(width: width, height: height, depth: 1),
            threadsPerThreadgroup: MTLSize(width: w, height: h, depth: 1)
        )
    }

    private func premultiplied(_ color: RGBAColor) -> SIMD4<Float> {
        SIMD4(Float(color.r * color.a), Float(color.g * color.a), Float(color.b * color.a), Float(color.a))
    }

    private func nowNanoseconds() -> Int64 {
        Int64(mach_absolute_time() * UInt64(timebase.numer) / UInt64(timebase.denom))
    }

    private static func texture(device: MTLDevice, size: CGSize) throws -> (surface: IOSurface, texture: MTLTexture) {
        let width = Int(size.width)
        let height = Int(size.height)
        let properties: [IOSurfacePropertyKey: Any] = [
            .width: width,
            .height: height,
            .pixelFormat: kCVPixelFormatType_32BGRA,
            .bytesPerElement: 4,
            .bytesPerRow: width * 4,
        ]
        guard let surface = IOSurface(properties: properties) else { throw CompositorError.surface }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        descriptor.usage = [.shaderRead, .shaderWrite]
        descriptor.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: descriptor, iosurface: surface, plane: 0) else {
            throw CompositorError.surface
        }
        return (surface, texture)
    }
}

enum CompositorError: LocalizedError {
    case device
    case shader(String)
    case surface

    var errorDescription: String? {
        switch self {
        case .device: return "Metal is not available"
        case .shader(let message): return message
        case .surface: return "Could not create an IOSurface texture"
        }
    }
}

private final class OutputTarget {
    let texture: MTLTexture
    let surface: IOSurface?
    var lastStamp: CFTimeInterval = 0
    init(texture: MTLTexture, surface: IOSurface?) {
        self.texture = texture
        self.surface = surface
    }
}

private final class TextPair {
    var current: MTLTexture
    var previous: MTLTexture
    var currentSurface: IOSurface
    var previousSurface: IOSurface
    var token = ""
    var started = CACurrentMediaTime()
    var duration = 0.0
    var kind: TransitionKind = .cut

    init(device: MTLDevice, size: CGSize) throws {
        let first = try Compositor.makePairTexture(device: device, size: size)
        let second = try Compositor.makePairTexture(device: device, size: size)
        current = first.texture
        currentSurface = first.surface
        previous = second.texture
        previousSurface = second.surface
    }

    func update(token: String, lines: [String], reference: String?, style: ContentStyle, role: RasterRole, hook: TransitionHook, imagePath: String? = nil, imageX: Double? = nil, imageY: Double? = nil, imageScale: Double? = nil, imageOpacity: Double = 1) {
        kind = hook.kind
        duration = hook.duration
        guard token != self.token else { return }
        swap(&current, &previous)
        swap(&currentSurface, &previousSurface)
        TextRasterizer.render(surface: currentSurface, lines: lines, reference: reference, style: style, role: role, imagePath: imagePath, imageX: imageX, imageY: imageY, imageScale: imageScale, imageOpacity: imageOpacity)
        started = CACurrentMediaTime()
        self.token = token
    }
}

extension Compositor {
    fileprivate static func makePairTexture(device: MTLDevice, size: CGSize) throws -> (surface: IOSurface, texture: MTLTexture) {
        try texture(device: device, size: size)
    }
}
