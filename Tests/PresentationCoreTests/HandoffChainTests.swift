import XCTest
@testable import PresentationCore

final class HandoffChainTests: XCTestCase {
    func testNextBackupInTheChain() {
        let chain = ["main", "lobby", "web"]
        XCTAssertEqual(HandoffChain.next(after: "main", chain: chain, unavailable: []), "lobby")
        XCTAssertEqual(HandoffChain.next(after: "main", chain: chain, unavailable: ["lobby"]), "web")
        XCTAssertEqual(HandoffChain.next(after: nil, chain: chain, unavailable: ["main"]), "lobby")
        XCTAssertEqual(HandoffChain.next(after: "zzz", chain: chain, unavailable: []), "main")
    }

    func testRunningOutOfBackups() {
        let chain = ["main", "lobby", "web"]
        XCTAssertNil(HandoffChain.next(after: "lobby", chain: chain, unavailable: ["web"]))
        XCTAssertNil(HandoffChain.next(after: "web", chain: chain, unavailable: []))
        XCTAssertNil(HandoffChain.next(after: nil, chain: [], unavailable: []))
    }
}
