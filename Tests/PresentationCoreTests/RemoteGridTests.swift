import XCTest
@testable import PresentationCore

final class RemoteGridTests: XCTestCase {
    func testRowsAreFilledLeftToRight() {
        XCTAssertEqual(RemoteGrid.layout(count: 5, columns: 2), [[0, 1], [2, 3], [4]])
        XCTAssertEqual(RemoteGrid.layout(count: 3, columns: 3), [[0, 1, 2]])
        XCTAssertEqual(RemoteGrid.layout(count: 4, columns: 1), [[0], [1], [2], [3]])
    }

    func testColumnsAreClampedAndEmptyIsEmpty() {
        XCTAssertEqual(RemoteGrid.layout(count: 7, columns: 99), [[0, 1, 2, 3, 4, 5], [6]])
        XCTAssertEqual(RemoteGrid.layout(count: 3, columns: 0), [[0], [1], [2]])
        XCTAssertEqual(RemoteGrid.layout(count: 0, columns: 3), [])
        XCTAssertEqual(RemoteGrid.layout(count: -2, columns: 3), [])
    }
}
