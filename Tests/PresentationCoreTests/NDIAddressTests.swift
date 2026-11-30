import XCTest
@testable import PresentationCore

final class NDIAddressTests: XCTestCase {
    func testPlainIPv4() {
        XCTAssertEqual(NDIAddress.parse("192.168.1.25"), NDIAddress(host: "192.168.1.25", port: nil))
        XCTAssertEqual(NDIAddress.parse("  10.0.0.7  "), NDIAddress(host: "10.0.0.7", port: nil))
    }

    func testHostWithPort() {
        XCTAssertEqual(NDIAddress.parse("192.168.1.25:5961"), NDIAddress(host: "192.168.1.25", port: 5961))
        XCTAssertEqual(NDIAddress.parse("cam-1.local:1"), NDIAddress(host: "cam-1.local", port: 1))
        XCTAssertEqual(NDIAddress.parse("cam-1.local:65535"), NDIAddress(host: "cam-1.local", port: 65535))
    }

    func testHostnames() {
        XCTAssertEqual(NDIAddress.parse("birddog-p200.local"), NDIAddress(host: "birddog-p200.local", port: nil))
        XCTAssertEqual(NDIAddress.parse("CAMERA1"), NDIAddress(host: "CAMERA1", port: nil))
    }

    func testRejectsBadInput() {
        for text in ["", "   ", "192.168.1.256", "192.168.1.25:0", "192.168.1.25:65536", "192.168.1.25:abc",
                     "192.168.1.25:", ":5961", "cam 1.local", "cam_1.local", "a:b:c", "1.2.3"] {
            XCTAssertNil(NDIAddress.parse(text), text)
        }
    }

    func testDisplay() {
        XCTAssertEqual(NDIAddress(host: "192.168.1.25", port: nil).display, "192.168.1.25")
        XCTAssertEqual(NDIAddress(host: "192.168.1.25", port: 5961).display, "192.168.1.25:5961")
    }
}
