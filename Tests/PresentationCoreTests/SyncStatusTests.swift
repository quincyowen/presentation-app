import XCTest
@testable import PresentationCore

final class SyncStatusTests: XCTestCase {
    func testText() {
        XCTAssertEqual(SyncStatus.text(lastSync: nil, now: 0), "Never synced")
        XCTAssertEqual(SyncStatus.text(lastSync: 100, now: 130), "Synced just now")
        XCTAssertEqual(SyncStatus.text(lastSync: 0, now: 150), "Synced 2 min ago")
        XCTAssertEqual(SyncStatus.text(lastSync: 0, now: 7300), "Synced 2 h ago")
        XCTAssertEqual(SyncStatus.text(lastSync: 0, now: 172_800), "Synced 2 d ago")
        XCTAssertEqual(SyncStatus.text(lastSync: 500, now: 100), "Synced just now")
    }

    func testNeedsSync() {
        XCTAssertTrue(SyncStatus.needsSync(lastSync: nil, now: 0, interval: 300))
        XCTAssertFalse(SyncStatus.needsSync(lastSync: 100, now: 399, interval: 300))
        XCTAssertTrue(SyncStatus.needsSync(lastSync: 100, now: 400, interval: 300))
    }
}
