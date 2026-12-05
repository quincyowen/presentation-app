import XCTest
@testable import PresentationCore

final class BoothAnnouncementTests: XCTestCase {
    func testAnnouncementBecomesAnEndpointWithoutATypedAddress() {
        let record = BonjourTXT.decode(BonjourTXTWriter.encode(BoothAnnouncement.text(name: "Presentation")))
        XCTAssertEqual(record["app"], "presentation")
        let endpoint = BoothAnnouncement.endpoint(name: "Presentation\\032Booth", host: "macbook.local.", port: 8742, token: nil)
        XCTAssertEqual(endpoint?.host, "macbook.local")
        XCTAssertEqual(endpoint?.port, 8742)
        XCTAssertNil(endpoint?.token)
        XCTAssertEqual(BonjourNames.display("Presentation\\032Booth"), "Presentation Booth")
        XCTAssertNil(BoothAnnouncement.endpoint(name: "Other", host: "", port: 8742, token: nil))
    }

    #if os(macOS)
    func testThisMacCanSeeTheAdvertisement() {
        let advertiser = BoothAdvertiser()
        let name = "Presentation Test"
        advertiser.start(name: name, port: 8742)
        let browser = NetServiceBrowser()
        let waiter = AnnouncementWaiter()
        browser.delegate = waiter
        browser.schedule(in: RunLoop.current, forMode: .default)
        browser.searchForServices(ofType: BoothAnnouncement.serviceType, inDomain: "local.")
        let deadline = Date().addingTimeInterval(4)
        while waiter.found == nil && Date() < deadline {
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.1))
        }
        browser.stop()
        advertiser.stop()
        XCTAssertEqual(waiter.found, name)
    }
    #endif
}

#if os(macOS)
private final class AnnouncementWaiter: NSObject, NetServiceBrowserDelegate {
    var found: String?
    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        if service.name == "Presentation Test" { found = service.name }
    }
}
#endif
