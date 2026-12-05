import XCTest
@testable import PresentationCore

final class HandoffLayersTests: XCTestCase {
    func testLayersAreUnitedInStackOrder() {
        XCTAssertEqual(HandoffLayers.merged(target: [.slide, .announcements], lost: [.lowerThird, .slide]), [.slide, .announcements, .lowerThird])
        XCTAssertEqual(HandoffLayers.merged(target: [], lost: [.mask, .background]), [.background, .mask])
    }

    func testAudioGoesLastAndEmptyIsEmpty() {
        XCTAssertEqual(HandoffLayers.merged(target: [.audio, .slide], lost: []), [.slide, .audio])
        XCTAssertEqual(HandoffLayers.merged(target: [], lost: []), [])
    }
}
