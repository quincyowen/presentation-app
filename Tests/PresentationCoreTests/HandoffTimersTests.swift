import XCTest
@testable import PresentationCore

final class HandoffTimersTests: XCTestCase {
    func testLostThenBackThenRestored() {
        var timers = HandoffTimers()
        timers.noteLost("main", at: 100)
        timers.noteLost("main", at: 101)
        XCTAssertFalse(timers.readyToHandOff("main", now: 101.9, grace: 2))
        XCTAssertTrue(timers.readyToHandOff("main", now: 102, grace: 2))
        timers.noteHandoff("main", at: 102)
        timers.noteBack("main", at: 105)
        timers.noteBack("main", at: 106)
        XCTAssertFalse(timers.readyToHandOff("main", now: 120, grace: 2))
        XCTAssertFalse(timers.readyToRestore("main", now: 109, stableSeconds: 5))
        XCTAssertTrue(timers.readyToRestore("main", now: 110, stableSeconds: 5))
        timers.noteRestored("main")
        XCTAssertFalse(timers.readyToRestore("main", now: 200, stableSeconds: 5))
    }

    func testCooldownAndUnknownOutputs() {
        var timers = HandoffTimers()
        timers.noteLost("main", at: 100)
        timers.noteHandoff("main", at: 102)
        timers.noteBack("main", at: 105)
        timers.noteRestored("main")
        timers.noteLost("main", at: 111)
        XCTAssertFalse(timers.readyToHandOff("main", now: 111.5, grace: 0))
        XCTAssertTrue(timers.readyToHandOff("main", now: 112, grace: 0))
        XCTAssertTrue(timers.readyToHandOff("main", now: 111.5, grace: 0, cooldown: 5))
        XCTAssertFalse(timers.readyToHandOff("lobby", now: 500, grace: 0))
        XCTAssertFalse(timers.readyToRestore("lobby", now: 500, stableSeconds: 0))
    }
}
