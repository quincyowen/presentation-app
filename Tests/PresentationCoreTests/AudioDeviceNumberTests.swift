import XCTest
@testable import PresentationCore

final class AudioDeviceNumberTests: XCTestCase {
    func testNormalIds() {
        XCTAssertEqual(AudioDeviceNumber.clean(73), 73)
        XCTAssertEqual(AudioDeviceNumber.clean(0), 0)
    }

    func testBadIdsAreZero() {
        XCTAssertEqual(AudioDeviceNumber.clean(nil), 0)
        XCTAssertEqual(AudioDeviceNumber.clean(-1), 0)
        XCTAssertEqual(AudioDeviceNumber.clean(Int(UInt32.max) + 1), 0)
    }
}
