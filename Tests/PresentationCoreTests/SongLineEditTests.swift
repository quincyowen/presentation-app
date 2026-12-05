import XCTest
@testable import PresentationCore

final class SongLineEditTests: XCTestCase {
    func testMove() {
        XCTAssertEqual(SongLineEdit.move(["a", "b", "c", "d"], from: 0, to: 2), ["b", "c", "a", "d"])
        XCTAssertEqual(SongLineEdit.move(["a", "b", "c", "d"], from: 3, to: 0), ["d", "a", "b", "c"])
        XCTAssertEqual(SongLineEdit.move(["a", "b"], from: 1, to: 1), ["a", "b"])
        XCTAssertEqual(SongLineEdit.move(["a", "b"], from: 0, to: 5), ["a", "b"])
    }

    func testJoinAndSplit() {
        XCTAssertEqual(SongLineEdit.join(["Amazing", " grace ", "x"], at: 0), ["Amazing grace", "x"])
        XCTAssertEqual(SongLineEdit.join(["a", "  "], at: 0), ["a"])
        XCTAssertEqual(SongLineEdit.join(["a"], at: 0), ["a"])
        XCTAssertEqual(SongLineEdit.join(["a", "b"], at: -1), ["a", "b"])
        XCTAssertEqual(SongLineEdit.split(["Amazing grace"], at: 0, offset: 7), ["Amazing", " grace"])
        XCTAssertEqual(SongLineEdit.split(["abc"], at: 0, offset: 3), ["abc"])
        XCTAssertEqual(SongLineEdit.split(["abc"], at: 0, offset: 0), ["abc"])
    }
}
