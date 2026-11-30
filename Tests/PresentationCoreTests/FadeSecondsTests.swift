import XCTest
@testable import PresentationCore

final class FadeSecondsTests: XCTestCase {
    func testMissingUsesDefault() {
        XCTAssertEqual(FadeSeconds.clean(nil), 0.4)
        XCTAssertEqual(FadeSeconds.clean(.nan), 0.4)
        XCTAssertEqual(FadeSeconds.clean(.infinity), 0.4)
    }

    func testClampsIntoRange() {
        XCTAssertEqual(FadeSeconds.clean(-2), 0)
        XCTAssertEqual(FadeSeconds.clean(1.5), 1.5)
        XCTAssertEqual(FadeSeconds.clean(30), 10)
    }
}
