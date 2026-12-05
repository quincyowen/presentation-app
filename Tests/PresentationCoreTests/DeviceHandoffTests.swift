import XCTest
@testable import PresentationCore

final class DeviceHandoffTests: XCTestCase {
    private func c(_ id: String, _ kind: String, _ battery: Int?, _ seen: Double) -> ControllerCandidate {
        ControllerCandidate(id: id, kind: kind, batteryPercent: battery, lastSeen: seen)
    }

    func testBestDeviceTakesOver() {
        let all = [c("m1", "mac", nil, 95), c("p1", "ipad", 80, 99), c("p2", "ipad", 90, 99), c("ph", "iphone", 50, 100), c("old", "mac", nil, 10)]
        XCTAssertEqual(DeviceHandoff.next(all, excluding: "m1", now: 100, staleAfter: 30), "p2")
        XCTAssertEqual(DeviceHandoff.next(all, excluding: nil, now: 100, staleAfter: 30), "m1")
        XCTAssertNil(DeviceHandoff.next(all, excluding: nil, now: 1000, staleAfter: 30))
    }

    func testBatteryTiesAndKinds() {
        XCTAssertEqual(DeviceHandoff.next([c("i1", "ipad", 10, 0), c("ph", "iphone", 20, 0)], excluding: nil, now: 0, staleAfter: 5), "ph")
        XCTAssertEqual(DeviceHandoff.next([c("b", "ipad", nil, 0), c("a", "ipad", 100, 0)], excluding: nil, now: 0, staleAfter: 5), "a")
        XCTAssertEqual(DeviceHandoff.next([c("p", "ipad", nil, 0), c("m", " Mac ", 20, 0)], excluding: nil, now: 0, staleAfter: 5), "m")
        XCTAssertEqual(DeviceHandoff.next([c("t", "tv", nil, 0), c("ph", "iPhone", 15, 0)], excluding: nil, now: 0, staleAfter: 5), "ph")
    }
}
