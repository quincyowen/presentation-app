import AVFoundation
import Foundation
import PresentationCore

/// AVFoundation camera or USB/HDMI capture device for the live input layer.
final class CameraFeed: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    struct Frame {
        var data: Data
        var width: Int
        var height: Int
        var stride: Int
    }

    private let lock = NSLock()
    private var session: AVCaptureSession?
    private var latest: Frame?
    private var token = 0
    private(set) var frames: UInt64 = 0

    static func devices() -> [(id: String, name: String)] {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external, .continuityCamera],
            mediaType: .video,
            position: .unspecified
        )
        return discovery.devices.map { ($0.uniqueID, $0.localizedName) }
    }

    func copyLatest() -> Frame? {
        lock.lock()
        defer { lock.unlock() }
        return latest
    }

    func stop() {
        lock.lock()
        token += 1
        let running = session
        session = nil
        latest = nil
        lock.unlock()
        running?.stopRunning()
    }

    func start(deviceID: String) throws {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            let wait = DispatchSemaphore(value: 0)
            AVCaptureDevice.requestAccess(for: .video) { _ in wait.signal() }
            _ = wait.wait(timeout: .now() + 25)
        }
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            throw PluginError.unavailable("Camera permission is off. System Settings → Privacy & Security → Camera.")
        }
        let devices = Self.devices()
        let id = deviceID.isEmpty ? devices.first?.id : deviceID
        guard let id, let device = AVCaptureDevice(uniqueID: id) else {
            throw PluginError.unavailable("No camera or capture card is connected.")
        }
        let capture = AVCaptureSession()
        capture.beginConfiguration()
        if capture.canSetSessionPreset(.hd1280x720) {
            capture.sessionPreset = .hd1280x720
        }
        let input = try AVCaptureDeviceInput(device: device)
        guard capture.canAddInput(input) else { throw PluginError.unavailable("That camera could not be opened.") }
        capture.addInput(input)
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        let queue = DispatchQueue(label: "presentation.camera")
        output.setSampleBufferDelegate(self, queue: queue)
        guard capture.canAddOutput(output) else { throw PluginError.unavailable("That camera could not be opened.") }
        capture.addOutput(output)
        capture.commitConfiguration()
        lock.lock()
        token += 1
        let previous = session
        session = capture
        lock.unlock()
        previous?.stopRunning()
        capture.startRunning()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixel = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        CVPixelBufferLockBaseAddress(pixel, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixel, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixel) else { return }
        let width = CVPixelBufferGetWidth(pixel)
        let height = CVPixelBufferGetHeight(pixel)
        let stride = CVPixelBufferGetBytesPerRow(pixel)
        guard width > 0, height > 0, stride >= width * 4 else { return }
        let data = Data(bytes: base, count: stride * height)
        lock.lock()
        latest = Frame(data: data, width: width, height: height, stride: stride)
        frames += 1
        lock.unlock()
    }
}
