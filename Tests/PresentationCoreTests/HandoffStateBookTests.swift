import XCTest
@testable import PresentationCore

final class HandoffStateBookTests: XCTestCase {
    func testEventsMoveEachOutput() {
        var book = HandoffStateBook()
        XCTAssertEqual(book.apply(.deviceLost, to: "main"), .lost)
        XCTAssertEqual(book.apply(.handedOff, to: "main"), .handedOff)
        XCTAssertEqual(book.apply(.deviceLost, to: "lobby"), .lost)
        XCTAssertEqual(book.ids(in: .lost), ["lobby"])
        XCTAssertEqual(book.ids(in: .handedOff), ["main"])
        XCTAssertEqual(book.apply(.deviceBack, to: "main"), .restoring)
        XCTAssertEqual(book.apply(.restored, to: "main"), .online)
        XCTAssertNil(book.states["main"])
        XCTAssertEqual(book.state(of: "lobby"), .lost)
    }

    func testOnlineOutputsAreNotStored() {
        var book = HandoffStateBook()
        XCTAssertEqual(book.state(of: "unknown"), .online)
        XCTAssertEqual(book.apply(.restored, to: "unknown"), .online)
        XCTAssertTrue(book.states.isEmpty)
        book.apply(.deviceLost, to: "b")
        book.apply(.deviceLost, to: "a")
        XCTAssertEqual(book.ids(in: .lost), ["a", "b"])
        XCTAssertEqual(book.ids(in: .online), [])
        book.apply(.deviceBack, to: "a")
        XCTAssertEqual(book.ids(in: .lost), ["b"])
    }
}
