import XCTest
@testable import PresentationCore

final class LyricTextStyleTests: XCTestCase {
    func testCaseStyles() {
        XCTAssertEqual(LyricTextStyle.apply("Amazing GRACE", style: "upper"), "AMAZING GRACE")
        XCTAssertEqual(LyricTextStyle.apply("Amazing GRACE", style: " Lower "), "amazing grace")
        XCTAssertEqual(LyricTextStyle.apply("aMAZING gRACE", style: "sentence"), "Amazing grace")
        XCTAssertEqual(LyricTextStyle.apply("", style: "sentence"), "")
    }

    func testOtherStylesLeaveTheLineAlone() {
        XCTAssertEqual(LyricTextStyle.apply("Keep ME", style: "none"), "Keep ME")
        XCTAssertEqual(LyricTextStyle.apply("Keep ME", style: "bogus"), "Keep ME")
    }
}
