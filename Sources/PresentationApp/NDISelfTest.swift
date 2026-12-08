import CNDI
import Foundation
import IOSurface
import PresentationCore

/// `--ndi-selftest <dir>`: publishes the real compositor output as the NDI source "PresentationApp Test" through the
/// same ndi-sender helper the app uses, finds it on the network with the NDI SDK finder, receives it through the
/// ndi-receiver helper, and compares received pixels with what was rendered. No window, no audio, and no other
/// NDI source is touched: only the source this test creates is received.
enum NDISelfTest {
    static let sourceName = "PresentationApp Test"

    static func directory() -> URL? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "--ndi-selftest") else { return nil }
        let path = args.indices.contains(index + 1) ? args[index + 1] : NSTemporaryDirectory() + "ndi-selftest"
        return URL(fileURLWithPath: path)
    }

    static func start(directory: URL) {
        let thread = Thread {
            let failures = run(directory: directory)
            exit(Int32(min(failures, 100)))
        }
        thread.name = "ndi-selftest"
        thread.start()
    }

    private static var lines: [String] = []
    private static var failures = 0

    private static func check(_ name: String, _ ok: Bool, _ detail: String = "") {
        lines.append("\(ok ? "PASS" : "FAIL") \(name)\(detail.isEmpty ? "" : " — \(detail)")")
        if !ok { failures += 1 }
    }

    private struct RGB { var r: Int; var g: Int; var b: Int }

    static func run(directory: URL) -> Int {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            let report = lines.joined(separator: "\n") + "\n\(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")\n"
            try? report.write(to: directory.appendingPathComponent("report.txt"), atomically: true, encoding: .utf8)
            FileHandle.standardOutput.write(Data(report.utf8))
        }
        check("NDI runtime loads", pa_ndi_load(nil) != 0, String(cString: pa_ndi_version()))
        guard let senderExe = HelperLocator.url(named: "ndi-sender"), let receiverExe = HelperLocator.url(named: "ndi-receiver") else {
            check("ndi helpers are next to the app", false)
            return failures
        }
        guard let compositor = try? Compositor() else {
            check("compositor starts", false)
            return failures
        }
        let width = 1280, height = 720
        let stride = UInt32(width * 2)
        let shm = "/pa-s-selftest"
        guard let sender = pa_sender_bridge_open(shm, UInt32(width), UInt32(height), stride, fourcc("UYVY"), 30, 1, stride * UInt32(height), sourceName, "") else {
            check("sender bridge opens", false, String(cString: pa_ndi_last_error()))
            return failures
        }
        let senderProcess = IsolatedNDIProcess(label: sourceName, executable: senderExe, arguments: [String(cString: pa_sender_bridge_shm_name(sender))])
        senderProcess.onLog = { line in lines.append("  sender: \(line)") }
        senderProcess.start()

        let output = RenderOutput(
            id: UUID(), name: sourceName, kind: .ndiFull, width: width, height: height, fps: 30,
            includeAlpha: false, alphaMode: .straight, layers: LayerKind.stackOrder, enabled: true, timingMark: false, sender: sender
        )
        let colors: [(String, RGBAColor)] = [
            ("red", RGBAColor(r: 0.85, g: 0.15, b: 0.1, a: 1)),
            ("blue", RGBAColor(r: 0.1, g: 0.25, b: 0.85, a: 1)),
        ]
        func show(_ color: RGBAColor) {
            var snapshot = RenderSnapshot()
            snapshot.outputs = [output]
            snapshot.screen = color
            snapshot.background = color
            snapshot.slideCleared = true
            snapshot.liveCleared = true
            compositor.setSnapshot(snapshot)
        }
        show(colors[0].1)
        compositor.start()

        var stopPulse = false
        let pulse = Thread {
            while !stopPulse {
                pa_sender_bridge_owner_pulse(sender)
                Thread.sleep(forTimeInterval: 0.1)
            }
        }
        pulse.start()
        defer {
            stopPulse = true
            compositor.stop()
            pa_sender_bridge_request_shutdown(sender)
            senderProcess.stop()
        }

        // Find our own source by name on the network.
        var found: PASourceInfo?
        if let finder = pa_ndi_finder_create() {
            let deadline = Date().addingTimeInterval(15)
            var buffer = [PASourceInfo](repeating: PASourceInfo(), count: 64)
            while found == nil && Date() < deadline {
                let count = Int(pa_ndi_finder_poll(finder, &buffer, Int32(buffer.count), 1000))
                for info in buffer.prefix(max(0, count)) {
                    var copy = info
                    let name = withUnsafeBytes(of: &copy.name) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
                    if name.hasSuffix("(\(sourceName))") { found = info }
                }
            }
            pa_ndi_finder_destroy(finder)
        }
        guard var source = found else {
            check("NDI finder sees \"\(sourceName)\"", false, "not found in 15 s")
            return failures
        }
        let fullName = withUnsafeBytes(of: &source.name) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
        let url = withUnsafeBytes(of: &source.url) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
        check("NDI finder sees \"\(sourceName)\"", true, fullName)

        guard let receiver = pa_recv_bridge_open("/pa-r-selftest", UInt32(3840 * 2160 * 4)) else {
            check("receiver bridge opens", false, String(cString: pa_ndi_last_error()))
            return failures
        }
        let receiverProcess = IsolatedNDIProcess(label: "selftest-receiver", executable: receiverExe, arguments: [String(cString: pa_recv_bridge_shm_name(receiver))])
        receiverProcess.onLog = { line in lines.append("  receiver: \(line)") }
        receiverProcess.start()
        pa_recv_bridge_set_source(receiver, fullName, url)
        defer {
            pa_recv_bridge_request_shutdown(receiver)
            receiverProcess.stop()
        }

        func receive(within seconds: Double) -> (RGB, UInt32, UInt32, UInt32)? {
            let deadline = Date().addingTimeInterval(seconds)
            var latest: (RGB, UInt32, UInt32, UInt32)?
            while Date() < deadline {
                pa_recv_bridge_owner_pulse(receiver)
                var number: UInt64 = 0, sendNS: Int64 = 0, recvNS: Int64 = 0
                var code: UInt32 = 0, w: UInt32 = 0, h: UInt32 = 0, rowBytes: UInt32 = 0
                let slot = pa_recv_bridge_acquire_latest(receiver, &number, &sendNS, &recvNS, &code, &w, &h, &rowBytes)
                if slot >= 0, let pointer = pa_recv_bridge_slot_ptr(receiver, slot) {
                    let base = pointer.assumingMemoryBound(to: UInt8.self)
                    let x = Int(w) / 2 & ~1, y = Int(h) / 2
                    let i = y * Int(rowBytes) + x * (code == fourcc("UYVY") || code == fourcc("UYVA") ? 2 : 4)
                    var rgb = RGB(r: 0, g: 0, b: 0)
                    if code == fourcc("UYVY") || code == fourcc("UYVA") {
                        let u = Double(base[i]) - 128, yy = (Double(base[i + 1]) - 16) * 255 / 219, v = Double(base[i + 2]) - 128
                        let k = 255.0 / 224.0
                        rgb = RGB(r: Int((yy + 1.5748 * v * k).rounded()), g: Int((yy - 0.1873 * u * k - 0.4681 * v * k).rounded()), b: Int((yy + 1.8556 * u * k).rounded()))
                    } else {
                        rgb = RGB(r: Int(base[i + 2]), g: Int(base[i + 1]), b: Int(base[i]))
                    }
                    pa_recv_bridge_release(receiver, slot)
                    latest = (rgb, code, w, h)
                }
                Thread.sleep(forTimeInterval: 0.1)
                if latest != nil && Date().addingTimeInterval(seconds - 1.5) > deadline { break }
            }
            return latest
        }

        func rendered() -> RGB? {
            guard let surface = compositor.previewSurface(id: output.id) else { return nil }
            surface.lock(options: .readOnly, seed: nil)
            defer { surface.unlock(options: .readOnly, seed: nil) }
            let base = surface.baseAddress.assumingMemoryBound(to: UInt8.self)
            let i = (surface.height / 2) * surface.bytesPerRow + (surface.width / 2) * 4
            return RGB(r: Int(base[i + 2]), g: Int(base[i + 1]), b: Int(base[i]))
        }

        for (index, (name, color)) in colors.enumerated() {
            if index > 0 { show(color) }
            Thread.sleep(forTimeInterval: 0.8)
            guard let got = receive(within: index == 0 ? 12 : 4) else {
                check("frames arrive over NDI (\(name))", false, "no frame received")
                continue
            }
            let local = rendered() ?? RGB(r: -999, g: -999, b: -999)
            check("frames arrive over NDI (\(name))", got.2 == UInt32(width) && got.3 == UInt32(height), "\(got.2)x\(got.3) fourcc \(fourccString(got.1))")
            let close = abs(got.0.r - local.r) <= 14 && abs(got.0.g - local.g) <= 14 && abs(got.0.b - local.b) <= 14
            check("received \(name) pixel matches the rendered output", close, "received rgb(\(got.0.r),\(got.0.g),\(got.0.b)) rendered rgb(\(local.r),\(local.g),\(local.b))")
        }
        let frames = pa_sender_bridge_frames_sent(sender)
        let connections = pa_sender_bridge_connections(sender)
        check("sender published frames and saw a receiver", frames > 30 && connections >= 1, "frames \(frames), connections \(connections)")
        return failures
    }

    private static func fourcc(_ text: String) -> UInt32 {
        let b = Array(text.utf8)
        return UInt32(b[0]) | UInt32(b[1]) << 8 | UInt32(b[2]) << 16 | UInt32(b[3]) << 24
    }

    private static func fourccString(_ code: UInt32) -> String {
        String(bytes: [UInt8(code & 0xff), UInt8(code >> 8 & 0xff), UInt8(code >> 16 & 0xff), UInt8(code >> 24 & 0xff)], encoding: .ascii) ?? "\(code)"
    }
}
