import XCTest
@testable import PresentationCore

final class PairedDeviceRowsTests: XCTestCase {
    func testAgesAndOrder() {
        let now = 100_000.0
        let devices = [
            PairedDevice(id: "c", name: "Phone", pairedAt: 96_400),
            PairedDevice(id: "d", name: "TV", pairedAt: now - 3 * 86_400),
            PairedDevice(id: "a", name: "iPad", pairedAt: 99_990),
            PairedDevice(id: "b", name: "  ", pairedAt: 99_880),
        ]
        XCTAssertEqual(PairedDeviceRows.rows(devices, now: now), [
            PairedDeviceRow(id: "a", name: "iPad", detail: "Paired just now"),
            PairedDeviceRow(id: "b", name: "b", detail: "Paired 2 minutes ago"),
            PairedDeviceRow(id: "c", name: "Phone", detail: "Paired 1 hour ago"),
            PairedDeviceRow(id: "d", name: "TV", detail: "Paired 3 days ago"),
        ])
    }

    func testFutureTimesTiesAndSingulars() {
        let rows = PairedDeviceRows.rows([
            PairedDevice(id: "x", name: "Zed", pairedAt: 500),
            PairedDevice(id: "y", name: "alpha", pairedAt: 500),
            PairedDevice(id: "z", name: "Old", pairedAt: 500 - 60),
            PairedDevice(id: "w", name: "Older", pairedAt: 500 - 86_400),
        ], now: 400)
        XCTAssertEqual(rows.map { $0.id }, ["y", "x", "z", "w"])
        XCTAssertEqual(rows.map { $0.detail }, ["Paired just now", "Paired just now", "Paired just now", "Paired 23 hours ago"])
        XCTAssertEqual(PairedDeviceRows.rows([PairedDevice(id: "m", name: "M", pairedAt: 0)], now: 60).first?.detail, "Paired 1 minute ago")
        XCTAssertEqual(PairedDeviceRows.rows([PairedDevice(id: "m", name: "M", pairedAt: 0)], now: 86_400).first?.detail, "Paired 1 day ago")
    }
}
