import XCTest
@testable import PresentationCore

final class ClearAllTests: XCTestCase {
    func testLayersPerMode() {
        XCTAssertEqual(ClearAll.layers(.all), [.background, .liveInput, .slide, .announcements, .overlay, .lowerThird, .messages, .audio])
        XCTAssertEqual(ClearAll.layers(.slides), [.slide, .lowerThird])
        XCTAssertEqual(ClearAll.layers(.media), [.background, .liveInput, .audio])
    }

    func testLitButtonsAndWhatStays() {
        XCTAssertFalse(ClearAll.lit(active: [.mask, .screenColor], mode: .all))
        XCTAssertTrue(ClearAll.lit(active: [.audio], mode: .media))
        XCTAssertFalse(ClearAll.lit(active: [.audio], mode: .slides))
        XCTAssertEqual(ClearAll.remaining(active: [.audio, .slide, .mask, .slide, .background], mode: .slides), [.background, .mask, .audio])
        XCTAssertEqual(ClearAll.remaining(active: [.slide], mode: .all), [])
        XCTAssertEqual(ClearAll.remaining(active: [.screenColor, .lowerThird], mode: .all), [.screenColor])
    }
}
