import XCTest
@testable import PresentationCore

final class BonjourDirectoryTests: XCTestCase {
    func testMergeSortsAndReplaces() {
        let zeta = BonjourService(name: "Zeta", port: 8742)
        let alpha = BonjourService(name: "alpha", port: 8742)
        let mid = BonjourService(name: "Mid", port: 8742)
        XCTAssertEqual(BonjourDirectory.merge([], adding: zeta), [zeta])
        XCTAssertEqual(BonjourDirectory.merge([zeta, alpha], adding: mid).map(\.name), ["alpha", "Mid", "Zeta"])
        let moved = BonjourService(name: "Mid", port: 9000)
        let replaced = BonjourDirectory.merge([zeta, mid], adding: moved)
        XCTAssertEqual(replaced.map(\.name), ["Mid", "Zeta"])
        XCTAssertEqual(replaced.first?.port, 9000)
    }

    func testRemoveMatchesAllThreeFields() {
        let zeta = BonjourService(name: "Zeta")
        let mid = BonjourService(name: "Mid")
        XCTAssertEqual(BonjourDirectory.remove([zeta, mid], name: "Mid", type: "_presentation._tcp", domain: "local."), [zeta])
        XCTAssertEqual(BonjourDirectory.remove([zeta, mid], name: "Mid", type: "_presentation._tcp", domain: "other."), [zeta, mid])
        XCTAssertEqual(BonjourDirectory.remove([], name: "Mid", type: "_presentation._tcp", domain: "local."), [])
    }
}
