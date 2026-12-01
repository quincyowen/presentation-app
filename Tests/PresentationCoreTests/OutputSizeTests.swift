import XCTest
@testable import PresentationCore

final class OutputSizeTests: XCTestCase {
    func testSizes() {
        XCTAssertEqual(OutputSize.clean(1280, fallback: 1920), 1280)
        XCTAssertEqual(OutputSize.clean(16, fallback: 1920), 16)
        XCTAssertEqual(OutputSize.clean(10000, fallback: 1920), 7680)
    }

    func testBadSizesUseFallback() {
        XCTAssertEqual(OutputSize.clean(nil, fallback: 1080), 1080)
        XCTAssertEqual(OutputSize.clean(0, fallback: 1920), 1920)
        XCTAssertEqual(OutputSize.clean(-5, fallback: 1080), 1080)
    }
}
