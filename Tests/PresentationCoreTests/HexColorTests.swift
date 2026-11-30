import XCTest
@testable import PresentationCore

final class HexColorTests: XCTestCase {
    func testSixDigits() {
        XCTAssertEqual(RGBAColor(hex: "#FF0000"), RGBAColor(r: 1, g: 0, b: 0, a: 1))
        XCTAssertEqual(RGBAColor(hex: "00ff00"), RGBAColor(r: 0, g: 1, b: 0, a: 1))
        XCTAssertEqual(RGBAColor(hex: " #FFFFFF "), RGBAColor(r: 1, g: 1, b: 1, a: 1))
    }

    func testEightDigitsHaveAlpha() throws {
        let color = try XCTUnwrap(RGBAColor(hex: "#0000FF80"))
        XCTAssertEqual(color.b, 1, accuracy: 0.0001)
        XCTAssertEqual(color.a, 128.0 / 255.0, accuracy: 0.0001)
        let gray = try XCTUnwrap(RGBAColor(hex: "808080"))
        XCTAssertEqual(gray.r, 128.0 / 255.0, accuracy: 0.0001)
    }

    func testRejectsBadInput() {
        for text in ["", "#", "#fff", "#12345", "#1234567", "#GG0000", "##FF0000", "FF00 00"] {
            XCTAssertNil(RGBAColor(hex: text), text)
        }
    }
}
