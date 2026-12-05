import XCTest
@testable import PresentationCore

final class RemoteStatusLineTests: XCTestCase {
    func testConnected() {
        XCTAssertEqual(RemoteStatusLine.text(connected: true, hostName: " Booth Mac ", retryInSeconds: nil, paired: true), "Connected to Booth Mac")
        XCTAssertEqual(RemoteStatusLine.text(connected: true, hostName: "Booth", retryInSeconds: nil, paired: false), "Not paired")
    }

    func testDisconnected() {
        XCTAssertEqual(RemoteStatusLine.text(connected: false, hostName: "", retryInSeconds: nil, paired: true), "Can't reach your Mac")
        XCTAssertEqual(RemoteStatusLine.text(connected: false, hostName: "Booth", retryInSeconds: 0, paired: true), "Reconnecting to Booth...")
        XCTAssertEqual(RemoteStatusLine.text(connected: false, hostName: "Booth", retryInSeconds: 7, paired: true), "Can't reach Booth. Retrying in 7s")
    }
}
