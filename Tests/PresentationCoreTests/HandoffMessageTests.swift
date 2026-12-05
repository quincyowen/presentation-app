import XCTest
@testable import PresentationCore

final class HandoffMessageTests: XCTestCase {
    func testMessageWithABackup() {
        XCTAssertEqual(HandoffMessage.text(lostName: "Main", targetName: "Lobby", layers: [.slide]), "Main lost. Lobby is now showing slide.")
        XCTAssertEqual(HandoffMessage.text(lostName: "Main", targetName: "Lobby", layers: [.slide, .overlay]), "Main lost. Lobby is now showing slide and overlay.")
        XCTAssertEqual(HandoffMessage.text(lostName: " Main ", targetName: "Lobby", layers: [.slide, .overlay, .lowerThird]), "Main lost. Lobby is now showing slide, overlay and lower third.")
        XCTAssertEqual(HandoffMessage.text(lostName: "Main", targetName: "Lobby", layers: []), "Main lost. Lobby is now showing nothing.")
    }

    func testMessageWithoutABackup() {
        XCTAssertEqual(HandoffMessage.text(lostName: "Main", targetName: nil, layers: [.slide]), "Main lost. No backup output is available.")
        XCTAssertEqual(HandoffMessage.text(lostName: "Main", targetName: "  ", layers: [.slide]), "Main lost. No backup output is available.")
    }
}
