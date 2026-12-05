import XCTest
@testable import PresentationCore

final class PairingCodeTests: XCTestCase {
    func testCodesAreMadeFromBytes() {
        XCTAssertEqual(PairingCode.make(from: [0, 0, 0, 5]), "000005")
        XCTAssertEqual(PairingCode.make(from: [0, 1, 226, 64]), "123456")
        XCTAssertEqual(PairingCode.make(from: [255, 255, 255, 255]), "967295")
        XCTAssertEqual(PairingCode.make(from: [0, 0, 0, 5, 99]), "000005")
        XCTAssertEqual(PairingCode.make(from: [1, 2, 3]), "")
    }

    func testCodesAreShownInTwoGroups() {
        XCTAssertEqual(PairingCode.display("123456"), "123 456")
        XCTAssertEqual(PairingCode.display(" 004567 "), "004 567")
        XCTAssertEqual(PairingCode.display("12345"), "12345")
        XCTAssertEqual(PairingCode.display("abcdef"), "abcdef")
    }
}
