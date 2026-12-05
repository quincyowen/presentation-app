import XCTest
@testable import PresentationCore

final class AirPlayResolutionTests: XCTestCase {
    func testNamedResolutions() {
        XCTAssertEqual(AirPlayResolution.size(for: "720p").width, 1280)
        XCTAssertEqual(AirPlayResolution.size(for: "720").height, 720)
        XCTAssertEqual(AirPlayResolution.size(for: " 4K ").width, 3840)
        XCTAssertEqual(AirPlayResolution.size(for: "uhd").height, 2160)
    }

    func testDefaultIs1080p() {
        for name in ["1080p", "auto", "", "banana", nil] as [String?] {
            let size = AirPlayResolution.size(for: name)
            XCTAssertEqual(size.width, 1920)
            XCTAssertEqual(size.height, 1080)
        }
    }
}
