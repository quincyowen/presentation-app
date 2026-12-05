import XCTest
@testable import PresentationCore

final class NDIHX3SettingsTests: XCTestCase {
    func testDefaultsAndRanges() {
        XCTAssertEqual(NDIHX3Settings.make(bitrate: nil, keyframe: nil, lowLatency: nil, width: 1920, height: 1080), NDIHX3Settings(bitrateMbps: 12, keyframeSeconds: 1.0, lowLatency: true))
        XCTAssertEqual(NDIHX3Settings.make(bitrate: nil, keyframe: nil, lowLatency: nil, width: 1280, height: 720).bitrateMbps, 8)
        XCTAssertEqual(NDIHX3Settings.make(bitrate: nil, keyframe: nil, lowLatency: nil, width: 3840, height: 2160).bitrateMbps, 20)
        XCTAssertEqual(NDIHX3Settings.make(bitrate: 100, keyframe: nil, lowLatency: nil, width: 1920, height: 1080).bitrateMbps, 50)
        XCTAssertEqual(NDIHX3Settings.make(bitrate: 1, keyframe: nil, lowLatency: nil, width: 1920, height: 1080).bitrateMbps, 2)
        XCTAssertEqual(NDIHX3Settings.make(bitrate: nil, keyframe: 0.2, lowLatency: nil, width: 1, height: 1).keyframeSeconds, 0.5)
        XCTAssertEqual(NDIHX3Settings.make(bitrate: nil, keyframe: 1.3, lowLatency: nil, width: 1, height: 1).keyframeSeconds, 1.5)
        XCTAssertEqual(NDIHX3Settings.make(bitrate: nil, keyframe: 9, lowLatency: false, width: 1, height: 1), NDIHX3Settings(bitrateMbps: 8, keyframeSeconds: 4.0, lowLatency: false))
    }

    func testSummary() {
        XCTAssertEqual(NDIHX3Settings(bitrateMbps: 12, keyframeSeconds: 1.0, lowLatency: true).summary, "12 Mbps, keyframe 1.0 s, low latency")
        XCTAssertEqual(NDIHX3Settings(bitrateMbps: 20, keyframeSeconds: 2.5, lowLatency: false).summary, "20 Mbps, keyframe 2.5 s")
    }
}
