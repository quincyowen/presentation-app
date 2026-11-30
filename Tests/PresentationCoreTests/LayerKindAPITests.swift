import XCTest
@testable import PresentationCore

final class LayerKindAPITests: XCTestCase {
    func testExactAndLooseNames() {
        XCTAssertEqual(LayerKind(apiName: "slide"), .slide)
        XCTAssertEqual(LayerKind(apiName: "lowerThird"), .lowerThird)
        XCTAssertEqual(LayerKind(apiName: "Lower Third"), .lowerThird)
        XCTAssertEqual(LayerKind(apiName: "screen-color"), .screenColor)
        XCTAssertEqual(LayerKind(apiName: " LIVE_INPUT "), .liveInput)
    }

    func testUnknownNames() {
        XCTAssertNil(LayerKind(apiName: ""))
        XCTAssertNil(LayerKind(apiName: "slides"))
        XCTAssertNil(LayerKind(apiName: "l3"))
    }
}
