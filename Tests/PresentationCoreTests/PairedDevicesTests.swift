import XCTest
@testable import PresentationCore

final class PairedDevicesTests: XCTestCase {
    func testAddingReplacesAndCaps() {
        let a = PairedDevice(id: "a", name: "Pastor iPhone", pairedAt: 1)
        let b = PairedDevice(id: "b", name: "Booth iPad", pairedAt: 2)
        let a2 = PairedDevice(id: "a", name: "Pastor iPhone 15", pairedAt: 3)
        XCTAssertEqual(PairedDevices.adding([], a), [a])
        XCTAssertEqual(PairedDevices.adding([a, b], a2), [b, a2])
        var full: [PairedDevice] = []
        for n in 1...20 { full.append(PairedDevice(id: "d\(n)", name: "Phone \(n)", pairedAt: Double(n))) }
        let newest = PairedDevice(id: "new", name: "New", pairedAt: 99)
        let result = PairedDevices.adding(full, newest)
        XCTAssertEqual(result.count, 20)
        XCTAssertFalse(result.contains(where: { $0.id == "d1" }))
        XCTAssertEqual(result.last, newest)
    }

    func testRemoving() {
        let a = PairedDevice(id: "a", name: "A", pairedAt: 1)
        let b = PairedDevice(id: "b", name: "B", pairedAt: 2)
        XCTAssertEqual(PairedDevices.removing([a, b], id: "a"), [b])
        XCTAssertEqual(PairedDevices.removing([a, b], id: "zzz"), [a, b])
    }
}
