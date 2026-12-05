import XCTest
@testable import PresentationCore

final class RemoteConnectionTests: XCTestCase {
    func testNormalLifeOfAConnection() {
        var state = RemoteConnectionState.disconnected
        state = RemoteConnection.next(state, .connect)
        XCTAssertEqual(state, .connecting)
        state = RemoteConnection.next(state, .succeeded)
        XCTAssertEqual(state, .connected)
        state = RemoteConnection.next(state, .lost)
        XCTAssertEqual(state, .reconnecting)
        state = RemoteConnection.next(state, .succeeded)
        XCTAssertEqual(state, .connected)
        XCTAssertEqual(RemoteConnection.next(.connected, .disconnect), .disconnected)
    }

    func testOtherEventsAreIgnoredOrFail() {
        XCTAssertEqual(RemoteConnection.next(.connecting, .failed), .disconnected)
        XCTAssertEqual(RemoteConnection.next(.reconnecting, .failed), .reconnecting)
        XCTAssertEqual(RemoteConnection.next(.connected, .connect), .connected)
        XCTAssertEqual(RemoteConnection.next(.disconnected, .lost), .disconnected)
        XCTAssertEqual(RemoteConnection.next(.reconnecting, .disconnect), .disconnected)
    }
}
