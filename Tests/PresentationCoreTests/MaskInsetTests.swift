import XCTest
@testable import PresentationCore

final class MaskInsetTests: XCTestCase {
    func testMissingUsesDefault() {
        XCTAssertEqual(MaskInset.clean(nil), 0.08)
        XCTAssertEqual(MaskInset.clean(.nan), 0.08)
        XCTAssertEqual(MaskInset.clean(.infinity), 0.08)
    }

    func testClampsIntoRange() {
        XCTAssertEqual(MaskInset.clean(-1), 0)
        XCTAssertEqual(MaskInset.clean(0.1), 0.1)
        XCTAssertEqual(MaskInset.clean(0.9), 0.4)
    }
}
