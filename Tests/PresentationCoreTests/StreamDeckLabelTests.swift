import XCTest
@testable import PresentationCore

final class StreamDeckLabelTests: XCTestCase {
    func testWrapping() {
        XCTAssertEqual(StreamDeckLabel.text("Amazing Grace", maxCharsPerLine: 8, maxLines: 3), "Amazing\nGrace")
        XCTAssertEqual(StreamDeckLabel.text("Walk In Loop", maxCharsPerLine: 12, maxLines: 2), "Walk In Loop")
        XCTAssertEqual(StreamDeckLabel.text("Blackout", maxCharsPerLine: 5, maxLines: 3), "Black\nout")
        XCTAssertEqual(StreamDeckLabel.text("Go\tLive now", maxCharsPerLine: 8, maxLines: 2), "Go Live\nnow")
    }

    func testOverflowAndEmpty() {
        XCTAssertEqual(StreamDeckLabel.text("Go to the next song now", maxCharsPerLine: 7, maxLines: 2), "Go to\nthe…")
        XCTAssertEqual(StreamDeckLabel.text("Supercalifragilistic", maxCharsPerLine: 6, maxLines: 2), "Superc\nalifr…")
        XCTAssertEqual(StreamDeckLabel.text("  ", maxCharsPerLine: 5, maxLines: 2), "")
    }
}
