import XCTest
@testable import PresentationCore

final class InputBandwidthTests: XCTestCase {
    func testApiValues() {
        XCTAssertEqual(InputBandwidth(apiValue: "lowest"), .lowest)
        XCTAssertEqual(InputBandwidth(apiValue: " LOW "), .lowest)
        XCTAssertEqual(InputBandwidth(apiValue: "highest"), .highest)
        XCTAssertEqual(InputBandwidth(apiValue: "full"), .highest)
        XCTAssertEqual(InputBandwidth(apiValue: nil), .highest)
        XCTAssertEqual(InputBandwidth(apiValue: "banana"), .highest)
    }

    func testNDIValuesAndRawValues() {
        XCTAssertEqual(InputBandwidth.highest.ndiValue, 100)
        XCTAssertEqual(InputBandwidth.lowest.ndiValue, 0)
        XCTAssertEqual(InputBandwidth.highest.rawValue, "highest")
        XCTAssertEqual(InputBandwidth.lowest.rawValue, "lowest")
        XCTAssertEqual(InputBandwidth.allCases, [.highest, .lowest])
    }

    func testLabels() {
        XCTAssertEqual(InputBandwidth.highest.label, "Full quality")
        XCTAssertEqual(InputBandwidth.lowest.label, "Low quality (preview)")
    }
}
