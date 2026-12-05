import XCTest
@testable import PresentationCore

final class BonjourTXTDecodeTests: XCTestCase {
    private func txt(_ parts: [String]) -> Data {
        var data = Data()
        for part in parts {
            data.append(UInt8(part.utf8.count))
            data.append(contentsOf: Array(part.utf8))
        }
        return data
    }

    func testEntriesAreRead() {
        XCTAssertEqual(BonjourTXT.decode(txt(["app=presentation", "v=2", "flag", "v=3"])), ["app": "presentation", "v": "2", "flag": ""])
        XCTAssertEqual(BonjourTXT.decode(txt(["token=a=b"])), ["token": "a=b"])
        XCTAssertEqual(BonjourTXT.decode(txt(["=x", "ok=1"])), ["ok": "1"])
    }

    func testEmptyAndTruncatedData() {
        XCTAssertEqual(BonjourTXT.decode(Data()), [:])
        XCTAssertEqual(BonjourTXT.decode(Data([5, 97, 61])), [:])
        XCTAssertEqual(BonjourTXT.decode(Data([0, 0])), [:])
    }
}
