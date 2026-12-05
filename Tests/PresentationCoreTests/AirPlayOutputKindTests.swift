import XCTest
@testable import PresentationCore

final class AirPlayOutputKindTests: XCTestCase {
    func testAirPlayIsAnOutputKind() throws {
        XCTAssertEqual(OutputKind.airPlay.title, "AirPlay")
        XCTAssertEqual(OutputKind.airPlay.rawValue, "airPlay")
        XCTAssertTrue(OutputKind.allCases.contains(.airPlay))
        XCTAssertEqual(OutputKind.allCases.count, 8)
        XCTAssertEqual(OutputKind.allCases.last, .airPlay)
        let data = try JSONEncoder().encode([OutputKind.airPlay, OutputKind.ndiFull])
        XCTAssertEqual(String(data: data, encoding: .utf8), #"["airPlay","ndiFull"]"#)
        XCTAssertEqual(try JSONDecoder().decode([OutputKind].self, from: data), [.airPlay, .ndiFull])
    }

    func testAPINamesUseTheSharedNameTable() {
        XCTAssertEqual(OutputKind(apiValue: "airplay"), .airPlay)
        XCTAssertEqual(OutputKind(apiValue: " AirPlay "), .airPlay)
        XCTAssertEqual(OutputKind(apiValue: "Apple TV"), .airPlay)
        XCTAssertEqual(OutputKind(apiValue: "air-play"), .airPlay)
        XCTAssertEqual(OutputKind(apiValue: "screen"), .physicalDisplay)
        XCTAssertEqual(OutputKind(apiValue: "HDMI"), .physicalDisplay)
        XCTAssertEqual(OutputKind(apiValue: "hx"), .ndiHX3)
        XCTAssertEqual(OutputKind(apiValue: "decklink"), .decklink)
        XCTAssertEqual(OutputKind(apiValue: "bogus"), .ndiFull)
        XCTAssertEqual(OutputKind(apiValue: nil), .ndiFull)
    }
}
