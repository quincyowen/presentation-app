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
}
