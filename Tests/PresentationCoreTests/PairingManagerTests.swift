import XCTest
@testable import PresentationCore

final class PairingManagerTests: XCTestCase {
    private let token = [UInt8](repeating: 0x0a, count: 32)
    private let tokenText = String(repeating: "0a", count: 32)

    func testPairingHappyPath() {
        let manager = PairingManager()
        XCTAssertEqual(manager.beginPairing(randomBytes: [0, 0, 0, 42], now: 100), "000 042")
        XCTAssertEqual(manager.submit(code: "000 042", deviceID: " ipad-1 ", deviceName: " Sarah's iPad ", tokenBytes: token, now: 110), .paired(token: tokenText))
        XCTAssertEqual(manager.devices, [PairedDevice(id: "ipad-1", name: "Sarah's iPad", pairedAt: 110)])
        XCTAssertTrue(manager.isAuthorized(token: tokenText))
        XCTAssertFalse(manager.isAuthorized(token: String(repeating: "0b", count: 32)))
        XCTAssertFalse(manager.isAuthorized(token: "short"))
        XCTAssertFalse(manager.isAuthorized(token: nil))
        XCTAssertEqual(manager.submit(code: "000042", deviceID: "ipad-2", deviceName: "", tokenBytes: token, now: 111), .noOffer)
        XCTAssertEqual(manager.beginPairing(randomBytes: [1], now: 112), "")
        XCTAssertEqual(manager.submit(code: "000042", deviceID: "ipad-2", deviceName: "", tokenBytes: token, now: 113), .noOffer)
    }

    func testWrongCodesLockOutThenUnlock() {
        let manager = PairingManager()
        _ = manager.beginPairing(randomBytes: [0, 0, 1, 0], now: 100)
        for _ in 0..<5 {
            XCTAssertEqual(manager.submit(code: "111111", deviceID: "p", deviceName: "Phone", tokenBytes: token, now: 101), .wrongCode)
        }
        XCTAssertEqual(manager.submit(code: "000256", deviceID: "p", deviceName: "Phone", tokenBytes: token, now: 101), .locked(secondsLeft: 30))
        XCTAssertEqual(manager.submit(code: "000256", deviceID: "p", deviceName: "Phone", tokenBytes: token, now: 120), .locked(secondsLeft: 11))
        XCTAssertTrue(manager.devices.isEmpty)
        XCTAssertEqual(manager.submit(code: "000 256", deviceID: "p", deviceName: "", tokenBytes: token, now: 140), .paired(token: tokenText))
        XCTAssertEqual(manager.devices.map { $0.name }, ["p"])
    }

    func testExpiryBadRequestsAndRemoval() {
        let manager = PairingManager()
        _ = manager.beginPairing(randomBytes: [0, 0, 0, 7], now: 100)
        XCTAssertEqual(manager.submit(code: "000007", deviceID: "tv", deviceName: "TV", tokenBytes: [1, 2, 3], now: 105), .badRequest)
        XCTAssertEqual(manager.submit(code: "000007", deviceID: "  ", deviceName: "TV", tokenBytes: token, now: 105), .badRequest)
        XCTAssertEqual(manager.submit(code: "000007", deviceID: "tv", deviceName: "TV", tokenBytes: token, now: 700), .expired)
        XCTAssertEqual(manager.submit(code: "000007", deviceID: "tv", deviceName: "TV", tokenBytes: token, now: 701), .noOffer)
        _ = manager.beginPairing(randomBytes: [0, 0, 0, 7], now: 800)
        XCTAssertEqual(manager.submit(code: "000007", deviceID: "tv", deviceName: "TV", tokenBytes: token, now: 801), .paired(token: tokenText))
        XCTAssertTrue(manager.isAuthorized(token: tokenText))
        manager.remove(deviceID: "tv")
        XCTAssertTrue(manager.devices.isEmpty)
        XCTAssertFalse(manager.isAuthorized(token: tokenText))
        let restored = PairingManager(devices: [PairedDevice(id: "old", name: "Old", pairedAt: 1)])
        XCTAssertEqual(restored.devices.count, 1)
        XCTAssertFalse(restored.isAuthorized(token: tokenText))
    }
}
