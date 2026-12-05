import XCTest
@testable import PresentationCore

final class BonjourTXTEncodeTests: XCTestCase {
    func testEntriesAreWrittenInKeyOrder() {
        var expected = Data([16])
        expected.append(contentsOf: Array("app=presentation".utf8))
        expected.append(3)
        expected.append(contentsOf: Array("v=2".utf8))
        XCTAssertEqual(BonjourTXTWriter.encode(["v": "2", "app": "presentation"]), expected)
        XCTAssertEqual(BonjourTXTWriter.encode(["flag": ""]), Data([5] + Array("flag=".utf8)))
    }

    func testEmptyKeysAndLongValuesAreSkipped() {
        XCTAssertEqual(BonjourTXTWriter.encode([:]), Data())
        XCTAssertEqual(BonjourTXTWriter.encode(["": "x"]), Data())
        XCTAssertEqual(BonjourTXTWriter.encode(["long": String(repeating: "a", count: 300)]), Data())
    }
}
