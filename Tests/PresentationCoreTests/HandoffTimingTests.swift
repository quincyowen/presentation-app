import XCTest
@testable import PresentationCore

final class HandoffTimingTests: XCTestCase {
    func testGraceAndCooldown() {
        XCTAssertFalse(HandoffTiming.shouldHandOff(lostSince: 100, now: 101.9, grace: 2))
        XCTAssertTrue(HandoffTiming.shouldHandOff(lostSince: 100, now: 102, grace: 2))
        XCTAssertTrue(HandoffTiming.shouldHandOff(lostSince: 100, now: 100, grace: -5))
        XCTAssertTrue(HandoffTiming.canHandOff(lastHandoff: nil, now: 5))
        XCTAssertFalse(HandoffTiming.canHandOff(lastHandoff: 100, now: 109))
        XCTAssertTrue(HandoffTiming.canHandOff(lastHandoff: 100, now: 110))
        XCTAssertTrue(HandoffTiming.canHandOff(lastHandoff: 100, now: 105, cooldown: 3))
    }

    func testRestoreWaitsForAStableDevice() {
        XCTAssertFalse(HandoffTiming.shouldRestore(backSince: nil, now: 500, stableSeconds: 5))
        XCTAssertFalse(HandoffTiming.shouldRestore(backSince: 100, now: 104, stableSeconds: 5))
        XCTAssertTrue(HandoffTiming.shouldRestore(backSince: 100, now: 105, stableSeconds: 5))
        XCTAssertTrue(HandoffTiming.shouldRestore(backSince: 100, now: 100, stableSeconds: -1))
    }
}
