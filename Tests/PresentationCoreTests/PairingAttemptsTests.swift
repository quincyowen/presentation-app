import XCTest
@testable import PresentationCore

final class PairingAttemptsTests: XCTestCase {
    func testLockoutGrowsAfterFiveFailures() {
        var attempts = PairingAttempts()
        for _ in 0..<4 { attempts = attempts.recordingFailure(at: 100) }
        XCTAssertEqual(attempts, PairingAttempts(failures: 4, lockedUntil: nil))
        attempts = attempts.recordingFailure(at: 100)
        XCTAssertEqual(attempts, PairingAttempts(failures: 5, lockedUntil: 130))
        attempts = attempts.recordingFailure(at: 200)
        XCTAssertEqual(attempts, PairingAttempts(failures: 6, lockedUntil: 260))
        XCTAssertEqual(PairingAttempts(failures: 19, lockedUntil: nil).recordingFailure(at: 0).lockedUntil, 600)
    }

    func testLockedWindowAndReset() {
        let locked = PairingAttempts(failures: 5, lockedUntil: 130)
        XCTAssertTrue(locked.isLocked(at: 129.9))
        XCTAssertFalse(locked.isLocked(at: 130))
        XCTAssertFalse(PairingAttempts().isLocked(at: 0))
        XCTAssertEqual(locked.recordingSuccess(), PairingAttempts())
    }
}
