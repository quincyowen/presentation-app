import XCTest
@testable import PresentationCore

final class RemoteSlideStripTests: XCTestCase {
    func testCentredWindow() {
        XCTAssertEqual(RemoteSlideStrip.window(count: 10, current: 5, size: 5), [3, 4, 5, 6, 7])
        XCTAssertEqual(RemoteSlideStrip.window(count: 10, current: 0, size: 5), [0, 1, 2, 3, 4])
        XCTAssertEqual(RemoteSlideStrip.window(count: 10, current: 9, size: 5), [5, 6, 7, 8, 9])
        XCTAssertEqual(RemoteSlideStrip.window(count: 10, current: 5, size: 4), [3, 4, 5, 6])
    }

    func testEdges() {
        XCTAssertEqual(RemoteSlideStrip.window(count: 3, current: 1, size: 5), [0, 1, 2])
        XCTAssertEqual(RemoteSlideStrip.window(count: 0, current: 0, size: 5), [])
        XCTAssertEqual(RemoteSlideStrip.window(count: 10, current: 2, size: 0), [])
        XCTAssertEqual(RemoteSlideStrip.window(count: 10, current: 50, size: 3), [7, 8, 9])
        XCTAssertEqual(RemoteSlideStrip.window(count: 10, current: -4, size: 3), [0, 1, 2])
    }
}
