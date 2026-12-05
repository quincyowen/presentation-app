import XCTest
@testable import PresentationCore

final class StreamDeckPagesTests: XCTestCase {
    private let six = ["b1", "b2", "b3", "b4", "b5", "b6"]

    func testPageCounts() {
        XCTAssertEqual(StreamDeckPages.pageCount(buttons: six, keys: 6), 1)
        XCTAssertEqual(StreamDeckPages.pageCount(buttons: six, keys: 4), 2)
        XCTAssertEqual(StreamDeckPages.pageCount(buttons: six, keys: 3), 3)
        XCTAssertEqual(StreamDeckPages.pageCount(buttons: [], keys: 4), 1)
        XCTAssertEqual(StreamDeckPages.pageCount(buttons: ["a", "b", "c"], keys: 1), 3)
    }

    func testPages() {
        XCTAssertEqual(StreamDeckPages.page(buttons: six, keys: 4, index: 0), ["b1", "b2", "b3"])
        XCTAssertEqual(StreamDeckPages.page(buttons: six, keys: 4, index: 1), ["b4", "b5", "b6"])
        XCTAssertEqual(StreamDeckPages.page(buttons: six, keys: 4, index: 9), ["b4", "b5", "b6"])
        XCTAssertEqual(StreamDeckPages.page(buttons: six, keys: 4, index: -2), ["b1", "b2", "b3"])
        XCTAssertEqual(StreamDeckPages.page(buttons: [], keys: 4, index: 0), [])
        XCTAssertEqual(StreamDeckPages.page(buttons: six, keys: 6, index: 0), six)
    }
}
