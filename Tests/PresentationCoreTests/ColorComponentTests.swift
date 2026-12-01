import XCTest
@testable import PresentationCore

final class ColorComponentTests: XCTestCase {
    func testClamps() {
        XCTAssertEqual(ColorComponent.clean(0.5, fallback: 0), 0.5)
        XCTAssertEqual(ColorComponent.clean(2, fallback: 0), 1)
        XCTAssertEqual(ColorComponent.clean(-1, fallback: 1), 0)
    }

    func testMissingUsesFallback() {
        XCTAssertEqual(ColorComponent.clean(nil, fallback: 1), 1)
        XCTAssertEqual(ColorComponent.clean(.nan, fallback: 0), 0)
        XCTAssertEqual(ColorComponent.clean(.infinity, fallback: 1), 1)
    }
}
