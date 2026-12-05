import Foundation

// Written by the Mac worker (pa15-swift-ndi-hx3-settings).
public struct NDIHX3Settings: Equatable {
    public var bitrateMbps: Int
    public var keyframeSeconds: Double
    public var lowLatency: Bool

    public init(bitrateMbps: Int, keyframeSeconds: Double, lowLatency: Bool) {
        self.bitrateMbps = bitrateMbps
        self.keyframeSeconds = keyframeSeconds
        self.lowLatency = lowLatency
    }

    public static func make(bitrate: Int?, keyframe: Double?, lowLatency: Bool?, width: Int, height: Int) -> NDIHX3Settings {
        let pixels = width * height
        let fallback = pixels <= 1280 * 720 ? 8 : (pixels <= 1920 * 1080 ? 12 : 20)
        let bitrateMbps = min(max(bitrate ?? fallback, 2), 50)
        
        let k = min(max(keyframe ?? 1.0, 0.5), 4.0)
        let keyframeSeconds = (k * 2).rounded() / 2
        
        let lowLatency = lowLatency ?? true
        
        return NDIHX3Settings(bitrateMbps: bitrateMbps, keyframeSeconds: keyframeSeconds, lowLatency: lowLatency)
    }

    public var summary: String {
        let keyframeString = String(format: "%.1f", keyframeSeconds)
        let latencyString = lowLatency ? ", low latency" : ""
        return "\(bitrateMbps) Mbps, keyframe \(keyframeString) s\(latencyString)"
    }
}
