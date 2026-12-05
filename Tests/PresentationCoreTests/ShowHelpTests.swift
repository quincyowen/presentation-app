import XCTest
@testable import PresentationCore

final class ShowHelpTests: XCTestCase {
    func testShortcutsAndEmptyStatesAreInPlainLanguage() {
        XCTAssertEqual(ShowHelp.shortcuts.map(\.action), ["Next slide", "Previous slide", "Clear all", "Show or hide the logo"])
        XCTAssertTrue(ShowHelp.emptyService.contains("library"))
        XCTAssertTrue(ShowHelp.emptySlides.contains("no slides"))
    }
}
