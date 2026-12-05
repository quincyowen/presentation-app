import XCTest
@testable import PresentationCore

final class ShowHelpTests: XCTestCase {
    func testShortcutsAndEmptyStatesAreInPlainLanguage() {
        XCTAssertEqual(ShowHelp.shortcuts.map(\.action), ["Next slide", "Previous slide", "Clear all", "Show or hide the logo"])
        XCTAssertTrue(ShowHelp.emptyService.contains("library"))
        XCTAssertTrue(ShowHelp.emptySlides.contains("no slides"))
    }

    func testEachShortcutNamesAKeyAndAnAction() {
        XCTAssertEqual(ShowHelp.shortcuts.map(\.keys), ["Space or Right arrow", "Left arrow", "Escape", "L"])
        XCTAssertTrue(ShowHelp.shortcuts.allSatisfy { !$0.action.isEmpty && !$0.keys.isEmpty })
    }

    func testShortcutKeysDoNotRepeat() {
        let keys = ShowHelp.shortcuts.map(\.keys)
        XCTAssertEqual(Set(keys).count, keys.count)
    }

    func testEmptyCopyStaysShortEnoughForTheBooth() {
        XCTAssertLessThan(ShowHelp.emptyService.count, 80)
        XCTAssertLessThan(ShowHelp.emptySlides.count, 80)
        XCTAssertFalse(ShowHelp.emptyService.contains("\n"))
    }
}
