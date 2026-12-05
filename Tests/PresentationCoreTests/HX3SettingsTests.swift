import XCTest
@testable import PresentationCore

final class HX3SettingsTests: XCTestCase {
    func testHX3IsUsedOnlyWhenTheSDKCanEncodeIt() {
        let enabled = HX3Gate.decide(sdkAvailable: true, status: "", settings: HX3Settings(bitrateMbps: 12, quality: "medium"))
        XCTAssertEqual(enabled, .use(HX3Settings(bitrateMbps: 12, quality: "medium")))
        let missing = HX3Gate.decide(sdkAvailable: false, status: "requires NDI Advanced licence")
        XCTAssertEqual(missing, .fallback("requires NDI Advanced licence Full NDI is still available."))
        let blank = HX3Gate.decide(sdkAvailable: false, status: "  ")
        XCTAssertEqual(blank, .fallback("NDI HX3 is not available in this SDK. Full NDI is still available."))
    }

    func testBitrateAndQualityStayInRange() {
        XCTAssertEqual(HX3Settings(bitrateMbps: 1, quality: "low").bitrateMbps, 4)
        XCTAssertEqual(HX3Settings(bitrateMbps: 200, quality: "nope").quality, "high")
        XCTAssertEqual(HX3Settings(bitrateMbps: 12, quality: " Medium ").quality, "medium")
    }

    func testABlankStatusStillNamesFullNDI() {
        XCTAssertEqual(HX3Gate.decide(sdkAvailable: false, status: ""), .fallback("NDI HX3 is not available in this SDK. Full NDI is still available."))
    }

    func testStandardSettingsAreUsedWhenTheSDKAllowsHX3() {
        XCTAssertEqual(HX3Gate.decide(sdkAvailable: true, status: "ready"), .use(.standard))
    }
}
