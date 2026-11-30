import XCTest
@testable import PresentationCore

final class APIFlagTests: XCTestCase {
    func testBoolsAndWords() {
        XCTAssertEqual(APIFlag.value(true, fallback: false), true)
        XCTAssertEqual(APIFlag.value(false, fallback: true), false)
        XCTAssertEqual(APIFlag.value(" On ", fallback: false), true)
        XCTAssertEqual(APIFlag.value("NO", fallback: true), false)
        XCTAssertEqual(APIFlag.value("1", fallback: false), true)
    }

    func testOtherValuesUseFallback() {
        XCTAssertEqual(APIFlag.value("maybe", fallback: true), true)
        XCTAssertEqual(APIFlag.value(nil, fallback: false), false)
        XCTAssertEqual(APIFlag.value(nil, fallback: true), true)
    }
}
