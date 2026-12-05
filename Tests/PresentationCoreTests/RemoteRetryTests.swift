import XCTest
@testable import PresentationCore

final class RemoteRetryTests: XCTestCase {
    func testDelaysGrow() {
        XCTAssertEqual(RemoteRetry.delay(afterFailures: 1), 0.5)
        XCTAssertEqual(RemoteRetry.delay(afterFailures: 2), 1)
        XCTAssertEqual(RemoteRetry.delay(afterFailures: 3), 2)
        XCTAssertEqual(RemoteRetry.delay(afterFailures: 4), 4)
    }

    func testNoDelayAndCap() {
        XCTAssertEqual(RemoteRetry.delay(afterFailures: -3), 0)
        XCTAssertEqual(RemoteRetry.delay(afterFailures: 0), 0)
        XCTAssertEqual(RemoteRetry.delay(afterFailures: 5), 8)
        XCTAssertEqual(RemoteRetry.delay(afterFailures: 1000), 8)
    }
}
